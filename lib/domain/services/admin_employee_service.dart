import 'package:sqflite/sqflite.dart';
import '../../core/database/app_database.dart';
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
      throw Exception('Access Denied: Admin only.');
  }

  String _now() => DateTime.now().toUtc().toIso8601String();

  Future<void> _audit(
    int eid,
    String action,
    int? targetId,
    String? details,
    Transaction txn,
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

  Future<int> createEmployee({
    required int adminId,
    required String fullName,
    required String code,
    required String email,
    required String phone,
    required int roleId,
    required String password,
  }) async {
    await _authorize(adminId);
    final name = fullName.trim();
    final c = code.trim().toUpperCase();
    final em = email.toLowerCase().trim();
    final ph = phone.trim();
    if (name.isEmpty) throw Exception('Full name is required.');
    if (c.isEmpty) throw Exception('Employee code is required.');
    if (!RegExp(r'^[\w\-\.]+@([\w\-]+\.)+[\w\-]{2,4}$').hasMatch(em))
      throw Exception('Invalid email.');
    if (!RegExp(r'^\+?\d{7,15}$').hasMatch(ph))
      throw Exception('Invalid phone.');
    if (password.length < 8)
      throw Exception('Password must be at least 8 characters.');
    if (await _adminRepo.codeExistsExcluding(c))
      throw Exception('Employee code already exists.');
    if (await _adminRepo.emailExistsExcluding(em))
      throw Exception('Email already in use.');
    if (await _adminRepo.phoneExistsExcluding(ph))
      throw Exception('Phone already in use.');
    if (await _adminRepo.customerEmailOrPhoneExists(em, ph))
      throw Exception('Email or phone already registered as customer.');
    if (roleId != 1 && roleId != 2)
      throw Exception('Only Staff and Manager roles can be created.');

    final salt = PasswordHasher.generateSalt();
    final hash = PasswordHasher.hashPassword(password, salt);
    final now = _now();
    final emp = EmployeeModel(
      roleId: roleId,
      employeeCode: c,
      fullName: name,
      email: em,
      phone: ph,
      passwordHash: hash,
      passwordSalt: salt,
      status: 'active',
      createdAt: now,
      updatedAt: now,
    );

    final db = await _db.db;
    return await db.transaction((txn) async {
      final id = await txn.insert('employees', emp.toMap());
      await _audit(
        adminId,
        AuditLogAction.employeeCreated,
        id,
        'Code: $c, Role: $roleId',
        txn,
      );
      return id;
    });
  }

  // ── Update ─────────────────────────────────────────────────────────────

  Future<void> updateEmployee({
    required int adminId,
    required int targetId,
    required String fullName,
    required String email,
    required String phone,
    required int roleId,
  }) async {
    await _authorize(adminId);
    final name = fullName.trim();
    final em = email.toLowerCase().trim();
    final ph = phone.trim();
    if (name.isEmpty) throw Exception('Full name is required.');
    if (!RegExp(r'^[\w\-\.]+@([\w\-]+\.)+[\w\-]{2,4}$').hasMatch(em))
      throw Exception('Invalid email.');
    if (!RegExp(r'^\+?\d{7,15}$').hasMatch(ph))
      throw Exception('Invalid phone.');
    if (await _adminRepo.emailExistsExcluding(em, excludeId: targetId))
      throw Exception('Email already in use.');
    if (await _adminRepo.phoneExistsExcluding(ph, excludeId: targetId))
      throw Exception('Phone already in use.');
    if (await _adminRepo.customerEmailOrPhoneExists(em, ph))
      throw Exception('Email or phone already registered as customer.');
    if (roleId != 1 && roleId != 2)
      throw Exception('Only Staff and Manager roles can be assigned.');
    if (targetId == adminId) throw Exception('Cannot modify your own account.');

    final existing = await _adminRepo.getById(targetId);
    if (existing == null) throw Exception('Employee not found.');
    if ((existing['role_id'] as int) == 3)
      throw Exception('Cannot modify Admin account.');
    final oldRole = existing['role_id'] as int;

    final db = await _db.db;
    await db.transaction((txn) async {
      final now = _now();
      await txn.update(
        'employees',
        {
          'full_name': name,
          'email': em,
          'phone': ph,
          'role_id': roleId,
          'updated_at': now,
        },
        where: 'id = ?',
        whereArgs: [targetId],
      );
      final details = <String>[];
      if (oldRole != roleId) details.add('Role: $oldRole → $roleId');
      await _audit(
        adminId,
        AuditLogAction.employeeUpdated,
        targetId,
        details.isEmpty ? null : details.join(', '),
        txn,
      );
      if (oldRole != roleId) {
        await _audit(
          adminId,
          AuditLogAction.employeeRoleChanged,
          targetId,
          'Role: $oldRole → $roleId',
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
    if (targetId == adminId) throw Exception('Cannot modify your own account.');
    final e = await _adminRepo.getById(targetId);
    if (e == null) throw Exception('Employee not found.');
    if ((e['role_id'] as int) == 3)
      throw Exception('Cannot modify Admin account.');
    if (e['status'] == status) throw Exception('Employee is already $status.');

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
