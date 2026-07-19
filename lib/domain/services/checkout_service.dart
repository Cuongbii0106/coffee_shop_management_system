import 'package:sqflite/sqflite.dart';
import '../../core/database/app_database.dart';
import '../../core/errors/business_exception.dart';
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

  // ── Helpers that already receive txn ──────────────────────────────────

  Future<int> _getDeliveryFee(DatabaseExecutor txn) async {
    final rows = await txn.query(
      'system_settings',
      where: 'setting_key = ?',
      whereArgs: ['delivery_fee'],
      limit: 1,
    );
    if (rows.isEmpty) return 15000;
    return int.tryParse(rows.first['setting_value'] as String) ?? 15000;
  }

  /// Read a boolean setting value BEFORE the transaction starts.
  /// This prevents deadlocks and ensures fast-fail for maintenance/closed checks.
  Future<bool> _readSettingBool(String key) async {
    final db = await _db.db;
    final rows = await db.query(
      'system_settings',
      where: 'setting_key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return false;
    return rows.first['setting_value'] == 'true';
  }

  /// Validate and create an order in a single transaction.
  /// Every query inside the callback uses [txn] — NEVER the global db.
  /// Maintenance and store-open checks happen BEFORE the transaction
  /// so that the customer's cart is preserved when ordering is blocked.
  /// Returns the created order ID.
  Future<int> placeOrder({
    required int customerId,
    required int addressId,
    int? promotionId,
    required String paymentMethod,
    String? deliveryNote,
  }) async {
    final db = await _db.db;

    // ── 00. Pre-transaction: maintenance & store-open checks ───────────
    // These MUST run before the transaction so the cart is not cleared
    // when ordering is blocked.
    print('[PLACE_ORDER_00_MAINTENANCE_CHECK]');
    if (await _readSettingBool('maintenance_mode')) {
      throw BusinessException(
        'The system is currently under maintenance. Please try again later.',
      );
    }
    if (!await _readSettingBool('store_open')) {
      throw BusinessException(
        'The store is currently closed and is not accepting orders.',
      );
    }

    final now = DateTime.now().toUtc().toIso8601String();
    final estimatedAt = DateTime.now()
        .toUtc()
        .add(const Duration(minutes: 20))
        .toIso8601String();

    print(
      '[PLACE_ORDER_TXN_START] customerId=$customerId addressId=$addressId',
    );

    return await db.transaction((txn) async {
      // ── 02. Verify customer ─────────────────────────────────────────
      print('[PLACE_ORDER_02_CUSTOMER_START]');
      final custRows = await txn.query(
        'customers',
        where: 'id = ? AND status = ?',
        whereArgs: [customerId, 'active'],
        limit: 1,
      );
      if (custRows.isEmpty) throw Exception('Account not available.');
      print('[PLACE_ORDER_02_CUSTOMER_DONE]');

      // ── 03. Verify address ──────────────────────────────────────────
      print('[PLACE_ORDER_03_ADDRESS_START]');
      final addrRows = await txn.query(
        'customer_addresses',
        where: 'id = ? AND customer_id = ?',
        whereArgs: [addressId, customerId],
        limit: 1,
      );
      if (addrRows.isEmpty) throw Exception('Delivery address not found.');
      final address = CustomerAddressModel.fromMap(addrRows.first);
      print('[PLACE_ORDER_03_ADDRESS_DONE]');

      // ── 04. Load cart items via txn ─────────────────────────────────
      print('[PLACE_ORDER_04_CART_START]');
      final cartItems = await _cartRepo.getCartItems(customerId, executor: txn);
      if (cartItems.isEmpty) throw Exception('Cart is empty.');
      print('[PLACE_ORDER_04_CART_DONE] itemCount=${cartItems.length}');

      // ── 05. Load cart item details via txn ──────────────────────────
      print('[PLACE_ORDER_05_VALIDATE_START]');
      final details = await _cartRepo.getCartItemDetails(
        customerId,
        executor: txn,
      );
      final unavailable = details.where((d) => !d.isAvailable).toList();
      if (unavailable.isNotEmpty) {
        throw Exception(
          'Some items are no longer available. Please review your cart.',
        );
      }
      print('[PLACE_ORDER_05_VALIDATE_DONE] detailCount=${details.length}');

      // ── 06. Calculate subtotal ──────────────────────────────────────
      print('[PLACE_ORDER_06_SUBTOTAL_START]');
      int subtotal = 0;
      for (final detail in details) {
        subtotal += detail.lineTotal;
      }
      print('[PLACE_ORDER_06_SUBTOTAL_DONE] subtotal=$subtotal');

      // ── 07. Validate promotion via txn ──────────────────────────────
      print('[PLACE_ORDER_07_PROMOTION_START]');
      int discountAmount = 0;
      String? voucherCode;
      if (promotionId != null) {
        final promo = await _promoRepo.findById(promotionId, executor: txn);
        if (promo == null || !promo.isUsable) {
          throw Exception('Voucher is no longer valid.');
        }
        if (subtotal < promo.minOrderValue) {
          throw Exception('Order does not meet minimum spend for voucher.');
        }
        discountAmount = promo.calculateDiscount(subtotal);
        voucherCode = promo.code;
      }
      print('[PLACE_ORDER_07_PROMOTION_DONE] discount=$discountAmount');

      // ── 08. Compute total + delivery fee ────────────────────────────
      final fee = await _getDeliveryFee(txn);
      final totalAmount = subtotal - discountAmount + fee;
      if (totalAmount < 0) throw Exception('Order total cannot be negative.');
      print('[PLACE_ORDER_08_TOTAL_DONE] fee=$fee total=$totalAmount');

      // ── 09. Generate unique order code ──────────────────────────────
      print('[PLACE_ORDER_09_CODE_START]');
      final orderCode = await _orderRepo.generateUniqueCode(txn);
      print('[PLACE_ORDER_09_CODE_DONE] code=$orderCode');

      // ── 10. Payment status ─────────────────────────────────────────
      final pStatus = paymentMethod == PaymentMethod.cash
          ? PaymentStatus.unpaid
          : PaymentStatus.pending;

      // ── 11. Insert order row ────────────────────────────────────────
      print('[PLACE_ORDER_11_ORDER_INSERT_START]');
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
      print('[PLACE_ORDER_11_ORDER_INSERT_DONE] orderId=$orderId');

      // ── 12. Insert order items + toppings ───────────────────────────
      print('[PLACE_ORDER_12_ITEMS_START]');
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

        for (final t in detail.toppings) {
          await txn.insert('order_item_toppings', {
            'order_item_id': oiId,
            'topping_name': t.toppingName,
            'topping_price': t.toppingPrice,
          });
        }
      }
      print('[PLACE_ORDER_12_ITEMS_DONE]');

      // ── 13. Insert payment ──────────────────────────────────────────
      print('[PLACE_ORDER_13_PAYMENT_START]');
      await txn.insert('payments', {
        'order_id': orderId,
        'method': paymentMethod,
        'amount': totalAmount,
        'status': pStatus,
        'created_at': now,
      });
      print('[PLACE_ORDER_13_PAYMENT_DONE]');

      // ── 14. Increment voucher usage ─────────────────────────────────
      if (promotionId != null) {
        print('[PLACE_ORDER_14_PROMOTION_USAGE_START]');
        await _promoRepo.incrementUsage(promotionId, txn);
        print('[PLACE_ORDER_14_PROMOTION_USAGE_DONE]');
      }

      // ── 15. Clear cart ──────────────────────────────────────────────
      print('[PLACE_ORDER_15_CART_CLEAR_START]');
      await txn.rawDelete(
        '''
        DELETE FROM cart_items WHERE cart_id IN
          (SELECT id FROM carts WHERE customer_id = ?)
      ''',
        [customerId],
      );
      print('[PLACE_ORDER_15_CART_CLEAR_DONE]');

      print('[PLACE_ORDER_16_COMMIT_DONE] orderId=$orderId');
      return orderId;
    });
  }
}
