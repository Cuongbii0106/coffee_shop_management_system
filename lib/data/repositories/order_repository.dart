import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import '../../core/database/app_database.dart';
import '../models/order_detail_model.dart';
import '../models/order_item_detail_model.dart';
import '../models/order_item_model.dart';
import '../models/order_item_topping_model.dart';
import '../models/order_model.dart';
import '../models/payment_model.dart';

class OrderRepository {
  final AppDatabase _db = AppDatabase.instance;

  // ── Order ──────────────────────────────────────────────────────────────

  Future<OrderModel?> getById(
    int orderId,
    int customerId, {
    DatabaseExecutor? executor,
  }) async {
    final db = executor ?? await _db.db;
    final rows = await db.query(
      'orders',
      where: 'id = ? AND customer_id = ?',
      whereArgs: [orderId, customerId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return OrderModel.fromMap(rows.first);
  }

  Future<OrderModel?> getByCode(String orderCode, int customerId) async {
    final db = await _db.db;
    final rows = await db.query(
      'orders',
      where: 'order_code = ? AND customer_id = ?',
      whereArgs: [orderCode, customerId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return OrderModel.fromMap(rows.first);
  }

  Future<List<OrderItemModel>> getOrderItems(int orderId) async {
    final db = await _db.db;
    final rows = await db.query(
      'order_items',
      where: 'order_id = ?',
      whereArgs: [orderId],
    );
    return rows.map((r) => OrderItemModel.fromMap(r)).toList();
  }

  Future<List<OrderItemToppingModel>> getOrderItemToppings(int itemId) async {
    final db = await _db.db;
    final rows = await db.query(
      'order_item_toppings',
      where: 'order_item_id = ?',
      whereArgs: [itemId],
    );
    return rows.map((r) => OrderItemToppingModel.fromMap(r)).toList();
  }

  Future<bool> belongsToCustomer(int orderId, int customerId) async {
    final db = await _db.db;
    final count = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM orders WHERE id = ? AND customer_id = ?',
        [orderId, customerId],
      ),
    );
    return (count ?? 0) > 0;
  }

  // ── Order code ─────────────────────────────────────────────────────────

  Future<String> generateUniqueCode(Transaction txn) async {
    final now = DateTime.now();
    final date =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    // Generate until unique
    for (int attempt = 0; attempt < 10; attempt++) {
      final rand = Random.secure().nextInt(999999).toString().padLeft(6, '0');
      final code = 'BRW-$date-$rand';
      final exists = Sqflite.firstIntValue(
        await txn.rawQuery('SELECT COUNT(*) FROM orders WHERE order_code = ?', [
          code,
        ]),
      );
      if (exists == 0) return code;
    }
    // Fallback with microsecond timestamp
    final fallback = 'BRW-$date-${now.microsecondsSinceEpoch % 1000000}';
    return fallback.toString().padRight(20, '0');
  }

  // ── Order history ──────────────────────────────────────────────────────

  Future<List<OrderModel>> getOrdersByCustomer(
    int customerId, {
    String? status,
  }) async {
    final db = await _db.db;
    final normalizedStatus = status?.trim().toLowerCase();
    String where = 'customer_id = ?';
    final args = <dynamic>[customerId];

    debugPrint(
      '[ORDER_HISTORY_QUERY] customerId=$customerId filter=$normalizedStatus',
    );

    if (normalizedStatus != null && normalizedStatus != 'all') {
      if (normalizedStatus == 'pending') {
        where += ' AND order_status IN (?, ?)';
        args.addAll(['pending_confirmation', 'confirmed']);
      } else if (normalizedStatus == 'preparing') {
        where += ' AND order_status IN (?, ?)';
        args.addAll(['preparing', 'ready']);
      } else {
        where += ' AND order_status = ?';
        args.add(normalizedStatus);
      }
    }
    // 'all' or null → no status filter, return everything

    final rows = await db.query(
      'orders',
      where: where,
      whereArgs: args,
      orderBy: 'created_at DESC',
    );
    debugPrint('[ORDER_HISTORY_RESULT] count=${rows.length}');
    return rows.map((r) => OrderModel.fromMap(r)).toList();
  }

  Future<Map<String, int>> getOrderCountByStatus(int customerId) async {
    final db = await _db.db;
    final rows = await db.rawQuery(
      '''
      SELECT order_status, COUNT(*) as cnt FROM orders
      WHERE customer_id = ? GROUP BY order_status
    ''',
      [customerId],
    );
    final map = <String, int>{};
    for (final r in rows) {
      map[r['order_status'] as String] = r['cnt'] as int;
    }
    return map;
  }

  // ── Order detail ───────────────────────────────────────────────────────

  Future<List<OrderItemDetailModel>> getOrderItemDetails(int orderId) async {
    final items = await getOrderItems(orderId);
    final result = <OrderItemDetailModel>[];
    for (final item in items) {
      final toppings = await getOrderItemToppings(item.id!);
      result.add(OrderItemDetailModel(orderItem: item, toppings: toppings));
    }
    return result;
  }

  Future<OrderDetailModel?> getOrderDetail(int orderId, int customerId) async {
    final order = await getById(orderId, customerId);
    if (order == null) return null;
    final items = await getOrderItemDetails(orderId);
    final db = await _db.db;
    final pRows = await db.query(
      'payments',
      where: 'order_id = ?',
      whereArgs: [orderId],
      limit: 1,
    );
    final payment = pRows.isNotEmpty ? PaymentModel.fromMap(pRows.first) : null;
    return OrderDetailModel(order: order, items: items, payment: payment);
  }

  // ── Cancel ─────────────────────────────────────────────────────────────

  Future<bool> cancelOrder({
    required int orderId,
    required int customerId,
    required String? reason,
    required Transaction txn,
  }) async {
    // Verify ownership + status
    final rows = await txn.query(
      'orders',
      where: 'id = ? AND customer_id = ?',
      whereArgs: [orderId, customerId],
      limit: 1,
    );
    if (rows.isEmpty) return false;

    final order = OrderModel.fromMap(rows.first);
    if (order.orderStatus != OrderStatus.pendingConfirmation) return false;

    final now = DateTime.now().toUtc().toIso8601String();

    // Update order
    await txn.update(
      'orders',
      {
        'order_status': OrderStatus.cancelled,
        'cancel_reason': reason?.trim().isEmpty == true ? null : reason?.trim(),
        'cancelled_at': now,
      },
      where: 'id = ?',
      whereArgs: [orderId],
    );

    // Handle payment
    final pRows = await txn.query(
      'payments',
      where: 'order_id = ?',
      whereArgs: [orderId],
      limit: 1,
    );
    if (pRows.isNotEmpty) {
      final pStatus = pRows.first['status'] as String;
      String newPStatus;
      if (pStatus == PaymentStatus.paid) {
        newPStatus = PaymentStatus.refunded; // local refund
      } else {
        newPStatus = PaymentStatus.failed;
      }
      await txn.update(
        'payments',
        {'status': newPStatus},
        where: 'order_id = ?',
        whereArgs: [orderId],
      );
      await txn.update(
        'orders',
        {'payment_status': newPStatus},
        where: 'id = ?',
        whereArgs: [orderId],
      );
    }

    // Restore voucher usage
    if (order.promotionId != null) {
      await txn.rawUpdate(
        'UPDATE promotions SET used_count = MAX(0, used_count - 1) WHERE id = ?',
        [order.promotionId],
      );
    }

    return true;
  }

  // ── Order creation ─────────────────────────────────────────────────────

  /// Insert order and return the new order ID.
  Future<int> insert(OrderModel order, {Transaction? txn}) async {
    final db = txn ?? await _db.db;
    return await db.insert('orders', order.toMap());
  }

  Future<int> insertItem(
    OrderItemModel item, {
    required Transaction txn,
  }) async {
    return await txn.insert('order_items', item.toMap());
  }

  Future<void> insertItemTopping(
    OrderItemToppingModel topping, {
    required Transaction txn,
  }) async {
    await txn.insert('order_item_toppings', topping.toMap());
  }
}
