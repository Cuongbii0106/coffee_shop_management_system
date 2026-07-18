import 'dart:math';
import '../../core/database/app_database.dart';
import '../../data/repositories/order_repository.dart';

class PaymentService {
  final AppDatabase _db = AppDatabase.instance;
  final OrderRepository _orderRepo = OrderRepository();

  String _generateTransactionCode() {
    final rand = Random.secure().nextInt(999999).toString().padLeft(6, '0');
    return 'TXN-${DateTime.now().millisecondsSinceEpoch}-$rand';
  }

  /// Confirm a local payment. Only for non-cash methods.
  /// Returns "paid" on success.
  Future<bool> confirmLocalPayment(int orderId, int customerId) async {
    final db = await _db.db;

    return await db.transaction((txn) async {
      // 1. Verify ownership + not cancelled
      final order = await _orderRepo.getById(orderId, customerId);
      if (order == null) throw Exception('Order not found.');
      if (order.orderStatus == 'cancelled') {
        throw Exception('Cannot confirm payment for a cancelled order.');
      }

      // 2. Get payment
      final rows = await txn.query(
        'payments',
        where: 'order_id = ?',
        whereArgs: [orderId],
        limit: 1,
      );
      if (rows.isEmpty) throw Exception('Payment not found.');

      final status = rows.first['status'] as String;
      final method = rows.first['method'] as String;

      // 3. Cash is handled differently
      if (method == 'cash')
        throw Exception('Cash payments do not need confirmation.');

      // 4. Already paid
      if (status == 'paid') return true;

      // 5. Only allow confirming pending payments
      if (status != 'pending') throw Exception('Cannot confirm this payment.');

      // 6. Generate transaction code
      final txnCode = _generateTransactionCode();
      final now = DateTime.now().toUtc().toIso8601String();

      // 7. Update payment
      await txn.update(
        'payments',
        {'status': 'paid', 'transaction_code': txnCode, 'paid_at': now},
        where: 'order_id = ?',
        whereArgs: [orderId],
      );

      // 8. Update order payment_status
      await txn.update(
        'orders',
        {'payment_status': 'paid'},
        where: 'id = ?',
        whereArgs: [orderId],
      );

      return true;
    });
  }
}
