import 'package:sqflite/sqflite.dart';
import '../../core/database/app_database.dart';
import '../../data/models/customer_address_model.dart';
import '../../data/models/order_model.dart';
import '../../data/repositories/cart_repository.dart';
import '../../data/repositories/order_repository.dart';
import '../../data/repositories/promotion_repository.dart';

class CheckoutService {
  final AppDatabase _db = AppDatabase.instance;
  final CartRepository _cartRepo = CartRepository();
  final PromotionRepository _promoRepo = PromotionRepository();
  final OrderRepository _orderRepo = OrderRepository();

  Future<int> _getDeliveryFee(Transaction txn) async {
    final rows = await txn.query(
      'system_settings',
      where: 'setting_key = ?',
      whereArgs: ['delivery_fee'],
      limit: 1,
    );
    if (rows.isEmpty) return 15000; // fallback
    return int.tryParse(rows.first['setting_value'] as String) ?? 15000;
  }

  Future<bool> _isStoreOpen(Transaction txn) async {
    final rows = await txn.query(
      'system_settings',
      where: 'setting_key = ?',
      whereArgs: ['store_open'],
      limit: 1,
    );
    if (rows.isEmpty) return false;
    return rows.first['setting_value'] == 'true';
  }

  Future<bool> _isMaintenanceMode(Transaction txn) async {
    final rows = await txn.query(
      'system_settings',
      where: 'setting_key = ?',
      whereArgs: ['maintenance_mode'],
      limit: 1,
    );
    if (rows.isEmpty) return false;
    return rows.first['setting_value'] == 'true';
  }

  /// Validate and create an order in a single transaction.
  /// Returns the created order ID.
  Future<int> placeOrder({
    required int customerId,
    required int addressId,
    int? promotionId,
    required String paymentMethod,
    String? deliveryNote,
  }) async {
    final db = await _db.db;
    final now = DateTime.now().toUtc().toIso8601String();
    final estimatedAt = DateTime.now()
        .toUtc()
        .add(const Duration(minutes: 20))
        .toIso8601String();

    return await db.transaction((txn) async {
      // 0. Check store status
      if (await _isMaintenanceMode(txn))
        throw Exception(
          'Ordering is temporarily unavailable due to maintenance.',
        );
      if (!await _isStoreOpen(txn))
        throw Exception('The store is currently closed.');

      // 1. Verify customer
      final custRows = await txn.query(
        'customers',
        where: 'id = ? AND status = ?',
        whereArgs: [customerId, 'active'],
        limit: 1,
      );
      if (custRows.isEmpty) throw Exception('Account not available.');

      // 2. Verify address
      final addrRows = await txn.query(
        'customer_addresses',
        where: 'id = ? AND customer_id = ?',
        whereArgs: [addressId, customerId],
        limit: 1,
      );
      if (addrRows.isEmpty) throw Exception('Delivery address not found.');
      final address = CustomerAddressModel.fromMap(addrRows.first);

      // 3. Verify cart not empty
      final cartItems = await _cartRepo.getCartItems(customerId);
      if (cartItems.isEmpty) throw Exception('Cart is empty.');

      // 4. Load cart item details (with availability check)
      final details = await _cartRepo.getCartItemDetails(customerId);
      final unavailable = details.where((d) => !d.isAvailable).toList();
      if (unavailable.isNotEmpty) {
        throw Exception(
          'Some items are no longer available. Please review your cart.',
        );
      }

      // 5. Recalculate subtotal from DB — do not trust external values
      int subtotal = 0;
      for (final detail in details) {
        subtotal += detail.lineTotal;
      }

      // 6. Validate and calculate discount
      int discountAmount = 0;
      String? voucherCode;
      if (promotionId != null) {
        final promo = await _promoRepo.findById(promotionId);
        if (promo == null || !promo.isUsable) {
          throw Exception('Voucher is no longer valid.');
        }
        if (subtotal < promo.minOrderValue) {
          throw Exception('Order does not meet minimum spend for voucher.');
        }
        discountAmount = promo.calculateDiscount(subtotal);
        voucherCode = promo.code;
      }

      // 7. Total
      final fee = await _getDeliveryFee(txn);
      final totalAmount = subtotal - discountAmount + fee;
      if (totalAmount < 0) throw Exception('Order total cannot be negative.');

      // 8. Generate order code
      final orderCode = await _orderRepo.generateUniqueCode(txn);

      // 9. Payment status
      final pStatus = paymentMethod == PaymentMethod.cash
          ? PaymentStatus.unpaid
          : PaymentStatus.pending;

      // 10. Insert order
      final orderId = await txn.insert('orders', {
        'order_code': orderCode,
        'customer_id': customerId,
        'address_id': addressId,
        'recipient_name': address.recipientName,
        'recipient_phone': address.phone,
        'delivery_address': address.addressLine,
        'delivery_note': deliveryNote?.trim().isEmpty == true
            ? null
            : deliveryNote?.trim(),
        'subtotal': subtotal,
        'discount_amount': discountAmount,
        'delivery_fee': fee,
        'total_amount': totalAmount,
        'promotion_id': promotionId,
        'voucher_code': voucherCode,
        'payment_method': paymentMethod,
        'payment_status': pStatus,
        'order_status': OrderStatus.pendingConfirmation,
        'estimated_at': estimatedAt,
        'created_at': now,
      });

      // 11. Insert order items (snapshot)
      for (final detail in details) {
        final item = detail.cartItem;
        final finalUnitPrice = detail.calculatedUnitPrice;
        final oiId = await txn.insert('order_items', {
          'order_id': orderId,
          'product_id': item.productId,
          'product_name': detail.productName,
          'product_image_path': detail.productImagePath,
          'size_name': item.sizeName,
          'sugar_level': item.sugarLevel,
          'ice_level': item.iceLevel,
          'quantity': item.quantity,
          'base_unit_price': item.unitPrice,
          'topping_total': detail.toppingTotal,
          'final_unit_price': finalUnitPrice,
          'note': item.note,
        });

        // Insert topping snapshots
        for (final t in detail.toppings) {
          await txn.insert('order_item_toppings', {
            'order_item_id': oiId,
            'topping_name': t.toppingName,
            'topping_price': t.toppingPrice,
          });
        }
      }

      // 12. Insert payment
      await txn.insert('payments', {
        'order_id': orderId,
        'method': paymentMethod,
        'amount': totalAmount,
        'status': pStatus,
        'created_at': now,
      });

      // 13. Increment voucher usage
      if (promotionId != null) {
        await _promoRepo.incrementUsage(promotionId, txn);
      }

      // 14. Clear cart
      await txn.rawDelete(
        '''
        DELETE FROM cart_items WHERE cart_id IN
          (SELECT id FROM carts WHERE customer_id = ?)
      ''',
        [customerId],
      );

      return orderId;
    });
  }
}
