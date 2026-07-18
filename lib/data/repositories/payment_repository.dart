import 'package:sqflite/sqflite.dart';
import '../../core/database/app_database.dart';
import '../models/payment_model.dart';

class PaymentRepository {
  final AppDatabase _db = AppDatabase.instance;

  Future<PaymentModel?> getForOrder(int orderId, int customerId) async {
    final db = await _db.db;
    final rows = await db.rawQuery(
      '''
      SELECT p.* FROM payments p
      JOIN orders o ON p.order_id = o.id
      WHERE p.order_id = ? AND o.customer_id = ?
      LIMIT 1
    ''',
      [orderId, customerId],
    );
    if (rows.isEmpty) return null;
    return PaymentModel.fromMap(rows.first);
  }

  Future<int> insert(PaymentModel payment, {required Transaction txn}) async {
    return await txn.insert('payments', payment.toMap());
  }
}
