import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import '../../core/database/app_database.dart';
import '../models/order_item_detail_model.dart';
import '../models/order_item_model.dart';
import '../models/order_item_topping_model.dart';
import '../models/order_model.dart';
import '../models/payment_model.dart';

class StaffOrderRepository {
  final AppDatabase _db = AppDatabase.instance;

  // ── Dashboard ──────────────────────────────────────────────────────────

  Future<Map<String, int>> getDashboardCounts() async {
    final db = await _db.db;
    final rows = await db.rawQuery(
      'SELECT order_status, COUNT(*) as cnt FROM orders GROUP BY order_status',
    );
    final map = <String, int>{};
    for (final r in rows) {
      final key = (r['order_status'] as String?) ?? 'unknown';
      final count = (r['cnt'] as num?)?.toInt() ?? 0;
      map[key] = count;
    }
    return map;
  }

  Future<int> getTodayCompletedCount() async {
    final db = await _db.db;
    final today = DateTime.now().toUtc().toIso8601String().substring(0, 10);
    final res = Sqflite.firstIntValue(
      await db.rawQuery(
        "SELECT COUNT(*) FROM orders WHERE order_status = 'completed' AND completed_at LIKE ?",
        ['$today%'],
      ),
    );
    return res ?? 0;
  }

  Future<int> getTodayRevenue() async {
    final db = await _db.db;
    final today = DateTime.now().toUtc().toIso8601String().substring(0, 10);
    final total = Sqflite.firstIntValue(
      await db.rawQuery(
        "SELECT COALESCE(SUM(total_amount), 0) FROM orders WHERE order_status = 'completed' AND completed_at LIKE ?",
        ['$today%'],
      ),
    );
    return total ?? 0;
  }

  Future<List<Map<String, dynamic>>> getRecentOrders({int limit = 5}) async {
    final db = await _db.db;
    return await db.rawQuery(
      '''
      SELECT o.*, c.full_name as customer_name, c.phone as customer_phone
      FROM orders o
      JOIN customers c ON o.customer_id = c.id
      ORDER BY o.created_at DESC LIMIT ?
    ''',
      [limit],
    );
  }

  // ── Order list ─────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getAllOrders({
    String? status,
    String? keyword,
    int limit = 200,
  }) async {
    final db = await _db.db;
    final normalized = status?.trim().toLowerCase();
    final conditions = <String>[];
    final args = <dynamic>[];

    debugPrint('[STAFF_ORDERS_QUERY] filter=$normalized keyword=$keyword');

    if (normalized != null && normalized != 'all') {
      if (normalized == 'pending') {
        conditions.add('o.order_status IN (?, ?)');
        args.addAll(['pending_confirmation', 'confirmed']);
      } else if (normalized == 'preparing') {
        conditions.add('o.order_status IN (?, ?)');
        args.addAll(['preparing', 'ready']);
      } else {
        conditions.add('o.order_status = ?');
        args.add(normalized);
      }
    }
    // 'all' or null → no status filter, return everything including bank-pending

    if (keyword != null && keyword.trim().isNotEmpty) {
      final k = '%${keyword.trim()}%';
      conditions.add(
        '(o.order_code LIKE ? OR c.full_name LIKE ? OR c.phone LIKE ?)',
      );
      args.addAll([k, k, k]);
    }
    final where = conditions.isEmpty ? '' : 'WHERE ${conditions.join(' AND ')}';

    final rows = await db.rawQuery(
      '''
      SELECT o.*, c.full_name as customer_name, c.phone as customer_phone,
        e.full_name as employee_name
      FROM orders o
      JOIN customers c ON o.customer_id = c.id
      LEFT JOIN employees e ON o.processed_by_employee_id = e.id
      $where
      ORDER BY o.created_at DESC LIMIT ?
    ''',
      [...args, limit],
    );
    debugPrint('[STAFF_ORDERS_QUERY_DONE] count=${rows.length}');
    return rows;
  }

  // ── Detail ─────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>?> getOrderForStaff(int orderId) async {
    final db = await _db.db;
    debugPrint('[STAFF_DETAIL_LOAD_START] orderId=$orderId');
    final rows = await db.rawQuery(
      '''
      SELECT o.*, c.full_name as customer_name, c.phone as customer_phone,
        e.full_name as employee_name
      FROM orders o
      JOIN customers c ON o.customer_id = c.id
      LEFT JOIN employees e ON o.processed_by_employee_id = e.id
      WHERE o.id = ? LIMIT 1
    ''',
      [orderId],
    );
    if (rows.isEmpty) {
      debugPrint('[STAFF_DETAIL_LOAD_DONE] found=false');
      return null;
    }
    debugPrint('[STAFF_DETAIL_LOAD_DONE] found=true');
    return rows.first;
  }

  Future<List<OrderItemDetailModel>> getOrderItemsDetail(int orderId) async {
    final db = await _db.db;
    final items = await db.query(
      'order_items',
      where: 'order_id = ?',
      whereArgs: [orderId],
    );
    final result = <OrderItemDetailModel>[];
    for (final item in items) {
      final oi = OrderItemModel.fromMap(item);
      final toppings = await db.query(
        'order_item_toppings',
        where: 'order_item_id = ?',
        whereArgs: [oi.id],
      );
      result.add(
        OrderItemDetailModel(
          orderItem: oi,
          toppings: toppings
              .map((t) => OrderItemToppingModel.fromMap(t))
              .toList(),
        ),
      );
    }
    return result;
  }

  Future<PaymentModel?> getPaymentForOrder(int orderId) async {
    final db = await _db.db;
    final rows = await db.query(
      'payments',
      where: 'order_id = ?',
      whereArgs: [orderId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return PaymentModel.fromMap(rows.first);
  }

  Future<List<Map<String, dynamic>>> getStatusHistory(int orderId) async {
    final db = await _db.db;
    final rows = await db.query(
      'order_status_history',
      where: 'order_id = ?',
      whereArgs: [orderId],
      orderBy: 'created_at ASC',
    );
    return rows; // Return raw maps — UI accesses fields with []
  }

  // ── Transition ─────────────────────────────────────────────────────────

  /// Returns the single allowed next status, or null if terminal.
  String? getNextStatus(String current) {
    const transitions = {
      'pending_confirmation': 'confirmed',
      'confirmed': 'preparing',
      'preparing': 'ready',
      'ready': 'delivering',
      'delivering': 'completed',
    };
    return transitions[current];
  }

  Future<bool> updateStatus({
    required int orderId,
    required String nextStatus,
    required int employeeId,
    required Transaction txn,
  }) async {
    final rows = await txn.query(
      'orders',
      where: 'id = ?',
      whereArgs: [orderId],
      limit: 1,
    );
    if (rows.isEmpty) return false;
    final order = OrderModel.fromMap(rows.first);

    // Validate transition
    final expected = getNextStatus(order.orderStatus);
    if (expected == null || expected != nextStatus) return false;

    // Payment check: prevent confirming non-paid online orders
    if (order.orderStatus == 'pending_confirmation' &&
        nextStatus == 'confirmed') {
      final pRows = await txn.query(
        'payments',
        where: 'order_id = ?',
        whereArgs: [orderId],
        limit: 1,
      );
      if (pRows.isEmpty) return false;
      final pStatus = (pRows.first['status'] as String?) ?? '';
      final pMethod = (pRows.first['method'] as String?) ?? '';
      if (pMethod != 'cash' && pStatus != 'paid') {
        debugPrint(
          '[STAFF_PROCESS_PAYMENT_CHECK] blocked: method=$pMethod status=$pStatus',
        );
        return false;
      }
      debugPrint(
        '[STAFF_PROCESS_PAYMENT_CHECK] allowed: method=$pMethod status=$pStatus',
      );
    }

    final now = DateTime.now().toUtc().toIso8601String();

    // Update order
    final updates = <String, dynamic>{
      'order_status': nextStatus,
      'processed_by_employee_id': employeeId,
      'updated_at': now,
    };
    switch (nextStatus) {
      case 'confirmed':
        updates['confirmed_at'] = now;
        break;
      case 'preparing':
        updates['preparing_at'] = now;
        break;
      case 'ready':
        updates['ready_at'] = now;
        break;
      case 'delivering':
        updates['delivering_at'] = now;
        break;
      case 'completed':
        updates['completed_at'] = now;
        // Cash -> auto-paid
        if (order.paymentMethod == 'cash') {
          await txn.update(
            'payments',
            {
              'status': 'paid',
              'paid_at': now,
              'transaction_code': 'CASH-${order.orderCode}',
            },
            where: 'order_id = ?',
            whereArgs: [orderId],
          );
          updates['payment_status'] = 'paid';
        }
        break;
    }
    final affected = await txn.update(
      'orders',
      updates,
      where: 'id = ? AND order_status = ?',
      whereArgs: [orderId, order.orderStatus],
    );
    debugPrint('[STAFF_PROCESS_ORDER_UPDATE_DONE] affected=$affected');
    if (affected == 0) {
      // Optimistic concurrency: status already changed by another actor
      return false;
    }

    // Insert history
    await txn.insert('order_status_history', {
      'order_id': orderId,
      'from_status': order.orderStatus,
      'to_status': nextStatus,
      'employee_id': employeeId,
      'created_at': now,
    });
    debugPrint('[STAFF_PROCESS_HISTORY_DONE]');

    return true;
  }
}
