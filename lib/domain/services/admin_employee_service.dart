import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import '../../core/database/app_database.dart';
import '../../core/errors/business_exception.dart';
import '../../core/security/password_hasher.dart';
import '../../data/models/audit_log_model.dart';
import '../../data/models/employee_model.dart';
import '../../data/repositories/admin_employee_repository.dart';
import '../../data/repositories/employee_repository.dart';

class AdminEmployeeService {
  final AppDatabase _db = AppDatabase.instance;
  final EmployeeRepository _employeeRepo = EmployeeRepository();
  final AdminEmployeeRepository _adminRepo = AdminEmployeeRepository();

  Future<void> _authorize(int employeeId) async {
    final e = await _employeeRepo.findById(employeeId);
    if (e == null || !e.isActive || !e.isAdmin)
      throw const BusinessException(
        'Access Denied: Admin only.',
        field: 'general',
      );
  }

  String _now() => DateTime.now().toUtc().toIso8601String();

  Future<void> _audit(
    int eid,
    String action,
    int? targetId,
    String? details,
    DatabaseExecutor txn,
  ) async {
    await txn.insert('audit_logs', {
      'employee_id': eid,
      'action': action,
      'entity_type': 'employee',
      'entity_id': targetId,
      'details': details,
      'created_at': _now(),
    });
  }

  // ── Create ──────────────────────────────────────────────────────────────

  /// Create a Staff employee account.
  ///
  /// [roleName] must match a non-admin role in the roles table.
  /// The role is resolved by name inside the transaction — no hardcoded IDs.
  Future<int> createEmployee({
    required int adminId,
    required String fullName,
    required String code,
    required String email,
    required String phone,
    required String roleName,
    required String password,
  }) async {
    // ── Pre-validation (light, outside txn) ────────────────────────────
    await _authorize(adminId);

    final name = fullName.trim();
    final c = code.trim().toUpperCase();
    final em = email.toLowerCase().trim();
    final ph = phone.trim();
    final rn = roleName.trim().toLowerCase();

    if (name.isEmpty)
      throw const BusinessException('Full name is required.', field: 'name');
    if (c.isEmpty)
      throw const BusinessException(
        'Employee code is required.',
        field: 'employeeCode',
      );
    if (!RegExp(r'STF\d{3}$').hasMatch(c))
      throw const BusinessException(
        'Employee code must be in format STF001.',
        field: 'employeeCode',
      );
    if (!RegExp(r'^[\w\-\.]+@([\w\-]+\.)+[\w\-]{2,4}$').hasMatch(em))
      throw const BusinessException('Invalid email.', field: 'email');
    if (!RegExp(r'^\+?\d{7,15}$').hasMatch(ph))
      throw const BusinessException('Invalid phone.', field: 'phone');
    if (password.length < 6)
      throw const BusinessException(
        'Password must contain at least 6 characters.',
        field: 'password',
      );
    if (rn.isEmpty)
      throw const BusinessException('A role must be selected.', field: 'role');

    debugPrint('[STAFF_CREATE_BUTTON]');
    debugPrint('[STAFF_CREATE_INPUT] code=$c email=$em role=$rn');
    debugPrint('[STAFF_CREATE_VALIDATE_START]');
    debugPrint('[STAFF_CREATE_VALIDATE_DONE]');

    final db = await _db.db;
    return await db.transaction((txn) async {
      debugPrint('[STAFF_CREATE_TXN_START]');

      // ── 01. Verify admin session still valid inside txn ──────────────
      debugPrint('[STAFF_CREATE_ADMIN_VERIFY_START]');
      final adminCheck = await txn.rawQuery(
        'SELECT e.id, e.status, r.name as role_name '
        'FROM employees e JOIN roles r ON e.role_id = r.id '
        'WHERE e.id = ? AND e.status = ? AND LOWER(r.name) = ?',
        [adminId, 'active', 'admin'],
      );
      if (adminCheck.isEmpty)
        throw const BusinessException(
          'Admin session expired.',
          field: 'general',
        );
      debugPrint('[STAFF_CREATE_ADMIN_VERIFY_DONE]');

      // ── 02. Lookup role by name (NOT by hardcoded ID) ───────────────
      debugPrint('[STAFF_CREATE_ROLE_LOOKUP_START]');
      final roleRow = await _adminRepo.lookupRoleByName(rn, executor: txn);
      if (roleRow == null) {
        throw const BusinessException(
          'The selected employee role is not available.',
          field: 'role',
        );
      }
      final resolvedRoleId = roleRow['id'] as int;
      final resolvedRoleName = roleRow['name'] as String;
      // Admin role cannot be assigned from the Create Staff form
      if (resolvedRoleName.toLowerCase() == 'admin') {
        throw const BusinessException(
          'Cannot assign the Admin role.',
          field: 'role',
        );
      }
      debugPrint(
        '[STAFF_CREATE_ROLE_LOOKUP_DONE] roleId=$resolvedRoleId roleName=$resolvedRoleName',
      );

      // ── 03. Duplicate checks inside transaction ──────────────────────
      debugPrint('[STAFF_CREATE_DUPLICATE_START]');
      if (await _adminRepo.codeExistsExcluding(c, executor: txn))
        throw BusinessException(
          'Employee code $c is already in use.',
          field: 'employeeCode',
        );
      if (await _adminRepo.emailExistsExcluding(em, executor: txn))
        throw BusinessException(
          'This email is already used by another employee.',
          field: 'email',
        );
      if (await _adminRepo.phoneExistsExcluding(ph, executor: txn))
        throw BusinessException(
          'This phone number is already used by another employee.',
          field: 'phone',
        );
      if (await _adminRepo.customerEmailOrPhoneExists(em, ph, executor: txn))
        throw BusinessException(
          'This email belongs to a customer account. Please use another email.',
          field: 'email',
        );
      debugPrint('[STAFF_CREATE_DUPLICATE_DONE]');

      // ── 04. Hash password ───────────────────────────────────────────
      final salt = PasswordHasher.generateSalt();
      final hash = PasswordHasher.hashPassword(password, salt);
      debugPrint('[STAFF_CREATE_HASH_DONE]');

      // ── 05. Insert employee ─────────────────────────────────────────
      debugPrint('[STAFF_CREATE_INSERT_START]');
      final now = _now();
      final emp = EmployeeModel(
        roleId: resolvedRoleId,
        employeeCode: c,
        fullName: name,
        email: em,
        phone: ph,
        passwordHash: hash,
        passwordSalt: salt,
        status: 'active',
        failedLoginAttempts: 0,
        createdAt: now,
        updatedAt: now,
      );
      final id = await txn.insert('employees', emp.toMap());
      debugPrint('[STAFF_CREATE_INSERT_DONE] employeeId=$id');

      // ── 06. Audit log (no password in details) ──────────────────────
      debugPrint('[STAFF_CREATE_AUDIT_START]');
      await _audit(
        adminId,
        AuditLogAction.employeeCreated,
        id,
        'Code: $c, Role: $resolvedRoleName, Email: $em',
        txn,
      );
      debugPrint('[STAFF_CREATE_AUDIT_DONE]');
      debugPrint('[STAFF_CREATE_COMMIT]');
      debugPrint('[STAFF_CREATE_DONE]');

      return id;
    });
  }

  // ── Update ─────────────────────────────────────────────────────────────

  /// Update an employee's profile. [roleName] is resolved inside a txn.
  Future<void> updateEmployee({
    required int adminId,
    required int targetId,
    required String fullName,
    required String email,
    required String phone,
    required String roleName,
  }) async {
    await _authorize(adminId);
    final name = fullName.trim();
    final em = email.toLowerCase().trim();
    final ph = phone.trim();
    final rn = roleName.trim().toLowerCase();

    if (name.isEmpty)
      throw const BusinessException('Full name is required.', field: 'name');
    if (!RegExp(r'^[\w\-\.]+@([\w\-]+\.)+[\w\-]{2,4}$').hasMatch(em))
      throw const BusinessException('Invalid email.', field: 'email');
    if (!RegExp(r'^\+?\d{7,15}$').hasMatch(ph))
      throw const BusinessException('Invalid phone.', field: 'phone');
    if (rn.isEmpty)
      throw const BusinessException('A role must be selected.', field: 'role');
    if (targetId == adminId)
      throw const BusinessException(
        'Cannot modify your own account.',
        field: 'general',
      );

    // Check duplicates outside txn for early feedback
    if (await _adminRepo.emailExistsExcluding(em, excludeId: targetId))
      throw BusinessException(
        'This email is already used by another employee.',
        field: 'email',
      );
    if (await _adminRepo.phoneExistsExcluding(ph, excludeId: targetId))
      throw BusinessException(
        'This phone number is already used by another employee.',
        field: 'phone',
      );
    if (await _adminRepo.customerEmailOrPhoneExists(em, ph))
      throw BusinessException(
        'This email belongs to a customer account. Please use another email.',
        field: 'email',
      );

    final existing = await _adminRepo.getById(targetId);
    if (existing == null)
      throw const BusinessException('Employee not found.', field: 'general');
    if ((existing['role_name'] as String?)?.toLowerCase() == 'admin')
      throw const BusinessException(
        'Cannot modify Admin account.',
        field: 'general',
      );

    final db = await _db.db;
    await db.transaction((txn) async {
      // Lookup role by name inside txn
      final roleRow = await _adminRepo.lookupRoleByName(rn, executor: txn);
      if (roleRow == null) {
        throw const BusinessException(
          'The selected employee role is not available.',
          field: 'role',
        );
      }
      final resolvedRoleId = roleRow['id'] as int;
      // Admin role cannot be assigned from the Edit form
      if ((roleRow['name'] as String).toLowerCase() == 'admin') {
        throw const BusinessException(
          'Cannot assign the Admin role.',
          field: 'role',
        );
      }

      final now = _now();
      await txn.update(
        'employees',
        {
          'full_name': name,
          'email': em,
          'phone': ph,
          'role_id': resolvedRoleId,
          'updated_at': now,
        },
        where: 'id = ?',
        whereArgs: [targetId],
      );

      final oldRole = existing['role_name'] as String? ?? '';
      if (oldRole.toLowerCase() != rn) {
        await _audit(
          adminId,
          AuditLogAction.employeeRoleChanged,
          targetId,
          'Role: $oldRole → $rn',
          txn,
        );
      } else {
        await _audit(
          adminId,
          AuditLogAction.employeeUpdated,
          targetId,
          'Name/email/phone updated',
          txn,
        );
      }
    });
  }

  // ── Status mutations ───────────────────────────────────────────────────

  Future<void> _changeStatus({
    required int adminId,
    required int targetId,
    required String status,
    required String action,
    String? reason,
  }) async {
    await _authorize(adminId);
    if (targetId == adminId)
      throw const BusinessException(
        'Cannot modify your own account.',
        field: 'general',
      );

    final e = await _adminRepo.getById(targetId);
    if (e == null)
      throw const BusinessException('Employee not found.', field: 'general');
    if ((e['role_name'] as String?)?.toLowerCase() == 'admin')
      throw const BusinessException(
        'Cannot modify Admin account.',
        field: 'general',
      );
    if (e['status'] == status)
      throw BusinessException('Employee is already $status.', field: 'general');

    final db = await _db.db;
    await db.transaction((txn) async {
      final now = _now();
      if (status == 'locked') {
        await _adminRepo.updateEmployee(targetId, {
          'status': 'locked',
          'locked_at': now,
          'updated_at': now,
        }, txn: txn);
      } else if (status == 'active') {
        await _adminRepo.updateEmployee(targetId, {
          'status': 'active',
          'locked_at': null,
          'failed_login_attempts': 0,
          'updated_at': now,
        }, txn: txn);
      } else if (status == 'disabled') {
        await _adminRepo.updateEmployee(targetId, {
          'status': 'disabled',
          'locked_at': null,
          'failed_login_attempts': 0,
          'updated_at': now,
        }, txn: txn);
      }
      await _audit(adminId, action, targetId, reason?.trim(), txn);
    });
  }

  Future<void> lockEmployee({
    required int adminId,
    required int targetId,
    String? reason,
  }) async {
    await _changeStatus(
      adminId: adminId,
      targetId: targetId,
      status: 'locked',
      action: AuditLogAction.employeeLocked,
      reason: reason,
    );
  }

  Future<void> unlockEmployee({
    required int adminId,
    required int targetId,
    String? reason,
  }) async {
    await _changeStatus(
      adminId: adminId,
      targetId: targetId,
      status: 'active',
      action: AuditLogAction.employeeUnlocked,
      reason: reason,
    );
  }

  Future<void> disableEmployee({
    required int adminId,
    required int targetId,
    String? reason,
  }) async {
    await _changeStatus(
      adminId: adminId,
      targetId: targetId,
      status: 'disabled',
      action: AuditLogAction.employeeDisabled,
      reason: reason,
    );
  }

  Future<void> enableEmployee({
    required int adminId,
    required int targetId,
    String? reason,
  }) async {
    await _changeStatus(
      adminId: adminId,
      targetId: targetId,
      status: 'active',
      action: AuditLogAction.employeeEnabled,
      reason: reason,
    );
  }
}
