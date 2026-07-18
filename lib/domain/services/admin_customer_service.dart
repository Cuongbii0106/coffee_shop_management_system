import '../../core/database/app_database.dart';
import '../../data/models/audit_log_model.dart';
import '../../data/repositories/admin_customer_repository.dart';
import '../../data/repositories/employee_repository.dart';

class AdminCustomerService {
  final AppDatabase _db = AppDatabase.instance;
  final EmployeeRepository _employeeRepo = EmployeeRepository();
  final AdminCustomerRepository _customerRepo = AdminCustomerRepository();

  Future<void> _authorizeAdmin(int employeeId) async {
    final e = await _employeeRepo.findById(employeeId);
    if (e == null || !e.isActive || !e.isAdmin)
      throw Exception('Access Denied: Admin only.');
  }

  Future<void> _doMutation({
    required int employeeId,
    required int customerId,
    required String status,
    required String action,
    String? reason,
  }) async {
    await _authorizeAdmin(employeeId);
    final customer = await _customerRepo.getById(customerId);
    if (customer == null) throw Exception('Customer not found.');
    if (customer['status'] == status)
      throw Exception('Customer is already $status.');

    final db = await _db.db;
    await db.transaction((txn) async {
      final now = DateTime.now().toUtc().toIso8601String();
      if (status == 'locked') {
        await _customerRepo.updateStatus(
          customerId,
          'locked',
          lockedAt: now,
          txn: txn,
        );
      } else if (status == 'active') {
        await _customerRepo.updateStatus(
          customerId,
          'active',
          lockedAt: null,
          failedAttempts: 0,
          txn: txn,
        );
      } else if (status == 'disabled') {
        await _customerRepo.updateStatus(
          customerId,
          'disabled',
          lockedAt: null,
          failedAttempts: 0,
          txn: txn,
        );
      }
      await txn.insert('audit_logs', {
        'employee_id': employeeId,
        'action': action,
        'entity_type': 'customer',
        'entity_id': customerId,
        'details': reason?.trim(),
        'created_at': now,
      });
    });
  }

  Future<void> lockCustomer({
    required int employeeId,
    required int customerId,
    String? reason,
  }) async {
    await _doMutation(
      employeeId: employeeId,
      customerId: customerId,
      status: 'locked',
      action: AuditLogAction.customerLocked,
      reason: reason,
    );
  }

  Future<void> unlockCustomer({
    required int employeeId,
    required int customerId,
    String? reason,
  }) async {
    await _doMutation(
      employeeId: employeeId,
      customerId: customerId,
      status: 'active',
      action: AuditLogAction.customerUnlocked,
      reason: reason,
    );
  }

  Future<void> disableCustomer({
    required int employeeId,
    required int customerId,
    String? reason,
  }) async {
    await _doMutation(
      employeeId: employeeId,
      customerId: customerId,
      status: 'disabled',
      action: AuditLogAction.customerDisabled,
      reason: reason,
    );
  }

  Future<void> enableCustomer({
    required int employeeId,
    required int customerId,
    String? reason,
  }) async {
    await _doMutation(
      employeeId: employeeId,
      customerId: customerId,
      status: 'active',
      action: AuditLogAction.customerEnabled,
      reason: reason,
    );
  }
}
