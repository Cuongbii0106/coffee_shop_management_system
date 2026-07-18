import '../../core/database/app_database.dart';
import '../../data/repositories/order_repository.dart';

class OrderService {
  final AppDatabase _db = AppDatabase.instance;
  final OrderRepository _orderRepo = OrderRepository();

  /// Cancel an order if it is in pending_confirmation status.
  /// Returns true on success, false if not allowed.
  Future<bool> cancelOrder({
    required int orderId,
    required int customerId,
    String? reason,
  }) async {
    final db = await _db.db;
    final result = await db.transaction((txn) async {
      return await _orderRepo.cancelOrder(
        orderId: orderId,
        customerId: customerId,
        reason: reason,
        txn: txn,
      );
    });
    return result;
  }
}
