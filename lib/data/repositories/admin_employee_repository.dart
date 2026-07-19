import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import '../../core/database/app_database.dart';
import '../../data/models/employee_model.dart';

class AdminEmployeeRepository {
  final AppDatabase _db = AppDatabase.instance;

  /// Look up a role ID by its name (case-insensitive).
  /// Returns the role [id] and [name], or null if not found.
  Future<Map<String, dynamic>?> lookupRoleByName(
    String roleName, {
    DatabaseExecutor? executor,
  }) async {
    final db = executor ?? await _db.db;
    final rows = await db.rawQuery(
      'SELECT id, name FROM roles WHERE LOWER(name) = LOWER(?) LIMIT 1',
      [roleName.trim()],
    );
    if (rows.isEmpty) return null;
    return rows.first;
  }

  /// Fetch roles that can be assigned in the Staff Registry.
  ///
  /// While dynamic RBAC (UC30) is not implemented, only the Staff role
  /// is assignable. Admin is excluded. Custom roles (manager, supervisor,
  /// etc.) are NOT assignable until UC30 is complete.
  Future<List<Map<String, dynamic>>> getAssignableStaffRoles({
    DatabaseExecutor? executor,
  }) async {
    final db = executor ?? await _db.db;
    return await db.rawQuery(
      "SELECT id, name FROM roles WHERE LOWER(name) = 'staff' ORDER BY name ASC",
    );
  }

  /// List employees visible to admin.
  ///
  /// - Excludes the admin role by name (not by ID).
  /// - [roleName] filters to a specific role by name.
  /// - [status] filters by employee status.
  /// - [keyword] searches across name, code, email, phone.
  Future<List<Map<String, dynamic>>> getEmployees({
    String? keyword,
    String? roleName,
    String? status,
    DatabaseExecutor? executor,
  }) async {
    debugPrint('[STAFF_REGISTRY_LOAD_START]');
    try {
      final db = executor ?? await _db.db;
      final conds = <String>['LOWER(r.name) != ?']; // Exclude admin by name
      final args = <dynamic>['admin'];
      if (status != null && status != 'all') {
        conds.add('e.status = ?');
        args.add(status);
      }
      if (roleName != null && roleName.isNotEmpty) {
        conds.add('LOWER(r.name) = LOWER(?)');
        args.add(roleName.trim());
      }
      if (keyword != null && keyword.trim().isNotEmpty) {
        final k = '%${keyword.trim()}%';
        conds.add(
          '(e.full_name LIKE ? OR e.employee_code LIKE ? OR e.email LIKE ? OR e.phone LIKE ?)',
        );
        args.addAll([k, k, k, k]);
      }
      final rows = await db.rawQuery(
        'SELECT e.id, e.employee_code, e.full_name, e.email, e.phone, '
        'e.status, e.failed_login_attempts, e.locked_at, e.created_at, '
        'e.role_id, r.name as role_name '
        'FROM employees e '
        'JOIN roles r ON e.role_id = r.id '
        'WHERE ${conds.join(' AND ')} '
        'ORDER BY e.created_at DESC',
        args,
      );
      debugPrint('[STAFF_REGISTRY_LOAD_DONE] count=${rows.length}');
      return rows;
    } catch (e, stack) {
      debugPrint('[STAFF_REGISTRY_LOAD_ERROR] $e');
      debugPrint('[STAFF_REGISTRY_LOAD_STACK] $stack');
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> getById(
    int id, {
    DatabaseExecutor? executor,
  }) async {
    final db = executor ?? await _db.db;
    final rows = await db.rawQuery(
      'SELECT e.*, r.name as role_name FROM employees e '
      'JOIN roles r ON e.role_id = r.id WHERE e.id = ?',
      [id],
    );
    if (rows.isEmpty) return null;
    return rows.first;
  }

  Future<bool> emailExistsExcluding(
    String email, {
    int? excludeId,
    DatabaseExecutor? executor,
  }) async {
    final db = executor ?? await _db.db;
    final e = email.toLowerCase().trim();
    if (excludeId != null) {
      final c = Sqflite.firstIntValue(
        await db.rawQuery(
          'SELECT COUNT(*) FROM employees WHERE email = ? AND id != ?',
          [e, excludeId],
        ),
      );
      return (c ?? 0) > 0;
    }
    final c = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM employees WHERE email = ?', [e]),
    );
    return (c ?? 0) > 0;
  }

  Future<bool> phoneExistsExcluding(
    String phone, {
    int? excludeId,
    DatabaseExecutor? executor,
  }) async {
    final db = executor ?? await _db.db;
    final p = phone.trim();
    if (excludeId != null) {
      final c = Sqflite.firstIntValue(
        await db.rawQuery(
          'SELECT COUNT(*) FROM employees WHERE phone = ? AND id != ?',
          [p, excludeId],
        ),
      );
      return (c ?? 0) > 0;
    }
    final c = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM employees WHERE phone = ?', [p]),
    );
    return (c ?? 0) > 0;
  }

  Future<bool> codeExistsExcluding(
    String code, {
    int? excludeId,
    DatabaseExecutor? executor,
  }) async {
    final db = executor ?? await _db.db;
    final c = code.trim().toUpperCase();
    if (excludeId != null) {
      final cnt = Sqflite.firstIntValue(
        await db.rawQuery(
          'SELECT COUNT(*) FROM employees WHERE employee_code = ? AND id != ?',
          [c, excludeId],
        ),
      );
      return (cnt ?? 0) > 0;
    }
    final cnt = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM employees WHERE employee_code = ?',
        [c],
      ),
    );
    return (cnt ?? 0) > 0;
  }

  Future<bool> customerEmailOrPhoneExists(
    String email,
    String phone, {
    DatabaseExecutor? executor,
  }) async {
    final db = executor ?? await _db.db;
    final cnt = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM customers WHERE email = ? OR phone = ?',
        [email.toLowerCase().trim(), phone.trim()],
      ),
    );
    return (cnt ?? 0) > 0;
  }

  Future<int> createEmployee(
    EmployeeModel emp, {
    DatabaseExecutor? executor,
  }) async {
    final db = executor ?? await _db.db;
    return await db.insert('employees', emp.toMap());
  }

  Future<void> updateEmployee(
    int id,
    Map<String, dynamic> data, {
    Transaction? txn,
    DatabaseExecutor? executor,
  }) async {
    final db = txn ?? executor ?? await _db.db;
    await db.update('employees', data, where: 'id = ?', whereArgs: [id]);
  }
}
