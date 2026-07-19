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

  /// Confirm a local demo payment. Only for non-cash methods.
  /// Every query inside the transaction uses [txn] — NEVER the global db.
  /// Returns true on success.
  Future<bool> confirmLocalPayment(int orderId, int customerId) async {
    final db = await _db.db;

    print('[PAYMENT_CONFIRM_START] orderId=$orderId customerId=$customerId');

    return await db.transaction((txn) async {
      print('[PAYMENT_TXN_START]');

      // ── 1. Verify order ownership + status via txn ──────────────────
      print('[PAYMENT_TXN_ORDER_LOOKUP_START]');
      final order = await _orderRepo.getById(
        orderId,
        customerId,
        executor: txn,
      );
      if (order == null) throw Exception('Order not found.');
      if (order.orderStatus == 'cancelled') {
        throw Exception('Cannot confirm payment for a cancelled order.');
      }
      print(
        '[PAYMENT_TXN_ORDER_LOOKUP_DONE] status=${order.orderStatus} paymentStatus=${order.paymentStatus}',
      );

      // ── 2. Lookup payment record via txn ────────────────────────────
      print('[PAYMENT_TXN_PAYMENT_LOOKUP_START]');
      final rows = await txn.query(
        'payments',
        where: 'order_id = ?',
        whereArgs: [orderId],
        limit: 1,
      );
      if (rows.isEmpty) throw Exception('Payment record not found.');
      print('[PAYMENT_TXN_PAYMENT_LOOKUP_DONE]');

      final status = rows.first['status'] as String;
      final method = rows.first['method'] as String;

      // ── 3. Guard: cash ──────────────────────────────────────────────
      if (method == 'cash') {
        throw Exception('Cash payments do not need confirmation.');
      }

      // ── 4. Idempotent: already paid ─────────────────────────────────
      if (status == 'paid') {
        print('[PAYMENT_TXN_ALREADY_PAID] Skipping, already paid');
        return true;
      }

      // ── 5. Guard: only pending ──────────────────────────────────────
      if (status != 'pending') {
        throw Exception('Cannot confirm this payment. Current status: $status');
      }

      // ── 6. Generate transaction code + timestamp ────────────────────
      final txnCode = _generateTransactionCode();
      final now = DateTime.now().toUtc().toIso8601String();

      // ── 7. Update payment record via txn ────────────────────────────
      print('[PAYMENT_TXN_PAYMENT_UPDATE_START]');
      await txn.update(
        'payments',
        {'status': 'paid', 'transaction_code': txnCode, 'paid_at': now},
        where: 'order_id = ?',
        whereArgs: [orderId],
      );
      print('[PAYMENT_TXN_PAYMENT_UPDATE_DONE]');

      // ── 8. Update order payment_status via txn ──────────────────────
      print('[PAYMENT_TXN_ORDER_UPDATE_START]');
      await txn.update(
        'orders',
        {'payment_status': 'paid'},
        where: 'id = ?',
        whereArgs: [orderId],
      );
      print('[PAYMENT_TXN_ORDER_UPDATE_DONE]');

      print('[PAYMENT_TXN_COMMIT_DONE] orderId=$orderId');
      return true;
    });
  }
}
