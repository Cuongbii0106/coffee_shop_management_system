import 'package:flutter/foundation.dart';
import '../../core/database/app_database.dart';
import '../../data/repositories/employee_repository.dart';
import '../../data/repositories/staff_order_repository.dart';

class StaffOrderService {
  final AppDatabase _db = AppDatabase.instance;
  final EmployeeRepository _employeeRepo = EmployeeRepository();
  final StaffOrderRepository _staffRepo = StaffOrderRepository();

  /// Authorize and update order status in a single transaction.
  /// Returns true on success, throws on failure.
  Future<bool> updateOrderStatus({
    required int orderId,
    required int employeeId,
  }) async {
    debugPrint(
      '[STAFF_PROCESS_PROVIDER_START] orderId=$orderId employeeId=$employeeId',
    );

    // Authorize (outside transaction — read-only)
    final employee = await _employeeRepo.findById(employeeId);
    if (employee == null || !employee.isActive) {
      throw Exception('Access Denied: Employee not active.');
    }
    if (!employee.isStaff && !employee.isManager && !employee.isAdmin) {
      throw Exception('Access Denied: Insufficient permissions.');
    }

    debugPrint('[STAFF_PROCESS_SERVICE_START]');
    final db = await _db.db;
    return await db.transaction((txn) async {
      debugPrint('[STAFF_PROCESS_TXN_START]');

      // 1. Lookup order via txn
      debugPrint('[STAFF_PROCESS_ORDER_LOOKUP_START]');
      final orderRows = await txn.query(
        'orders',
        where: 'id = ?',
        whereArgs: [orderId],
        limit: 1,
      );
      if (orderRows.isEmpty) throw Exception('Order not found.');
      debugPrint('[STAFF_PROCESS_ORDER_LOOKUP_DONE]');
      final currentStatus = (orderRows.first['order_status'] as String?) ?? '';
      debugPrint(
        '[STAFF_PROCESS_BUTTON] orderId=$orderId currentStatus=$currentStatus',
      );

      // 2. Determine next status
      debugPrint('[STAFF_PROCESS_VALIDATE_START]');
      final nextStatus = _staffRepo.getNextStatus(currentStatus);
      if (nextStatus == null) {
        throw Exception('Cannot update status from $currentStatus.');
      }
      debugPrint('[STAFF_PROCESS_VALIDATE_DONE] nextStatus=$nextStatus');

      // 3. Update via repository with optimistic concurrency
      final ok = await _staffRepo.updateStatus(
        orderId: orderId,
        nextStatus: nextStatus,
        employeeId: employeeId,
        txn: txn,
      );
      if (!ok) {
        throw Exception(
          'Status update failed. The order may have already changed.',
        );
      }

      // 4. Insert notification
      final orderCode = (orderRows.first['order_code'] as String?) ?? '';
      final customerId = (orderRows.first['customer_id'] as num?)?.toInt() ?? 0;
      debugPrint('[STAFF_PROCESS_NOTIFICATION_START]');
      await txn.insert('notifications', {
        'customer_id': customerId,
        'order_id': orderId,
        'title': _notificationTitle(nextStatus),
        'message': _notificationMessage(nextStatus, orderCode),
        'type': 'order_status',
        'is_read': 0,
        'created_at': DateTime.now().toUtc().toIso8601String(),
      });
      debugPrint('[STAFF_PROCESS_NOTIFICATION_DONE]');

      debugPrint('[STAFF_PROCESS_TXN_COMMIT]');
      return true;
    });
  }

  String _notificationTitle(String status) {
    switch (status) {
      case 'confirmed':
        return 'Order Confirmed';
      case 'preparing':
        return 'Preparing Your Order';
      case 'ready':
        return 'Order Ready';
      case 'delivering':
        return 'Order On The Way';
      case 'completed':
        return 'Order Completed';
      default:
        return 'Order Updated';
    }
  }

  String _notificationMessage(String status, String orderCode) {
    switch (status) {
      case 'confirmed':
        return 'Your order $orderCode has been confirmed.';
      case 'preparing':
        return 'Your order $orderCode is being prepared.';
      case 'ready':
        return 'Your order $orderCode is ready.';
      case 'delivering':
        return 'Your order $orderCode is being delivered.';
      case 'completed':
        return 'Your order $orderCode has been completed. You can now leave a review.';
      default:
        return 'Your order $orderCode status has been updated.';
    }
  }
}
