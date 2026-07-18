import 'package:sqflite/sqflite.dart';
import '../../core/database/app_database.dart';
import '../../data/models/employee_model.dart';

class AdminEmployeeRepository {
  final AppDatabase _db = AppDatabase.instance;

  Future<List<Map<String, dynamic>>> getEmployees({
    String? keyword,
    int? roleId,
    String? status,
  }) async {
    final db = await _db.db;
    final conds = <String>['e.role_id != ?']; // Exclude admin
    final args = <dynamic>[3]; // role 3 = admin
    if (status != null && status != 'all') {
      conds.add('e.status = ?');
      args.add(status);
    }
    if (roleId != null) {
      conds.add('e.role_id = ?');
      args.add(roleId);
    }
    if (keyword != null && keyword.trim().isNotEmpty) {
      final k = '%${keyword.trim()}%';
      conds.add(
        '(e.full_name LIKE ? OR e.employee_code LIKE ? OR e.email LIKE ? OR e.phone LIKE ?)',
      );
      args.addAll([k, k, k, k]);
    }
    return await db.rawQuery(
      'SELECT e.id, e.employee_code, e.full_name, e.email, e.phone, e.status, e.failed_login_attempts, e.locked_at, e.created_at, e.role_id, r.name as role_name FROM employees e JOIN roles r ON e.role_id = r.id WHERE ${conds.join(' AND ')} ORDER BY e.created_at DESC',
      args,
    );
  }

  Future<Map<String, dynamic>?> getById(int id) async {
    final db = await _db.db;
    final rows = await db.rawQuery(
      'SELECT e.*, r.name as role_name FROM employees e JOIN roles r ON e.role_id = r.id WHERE e.id = ?',
      [id],
    );
    if (rows.isEmpty) return null;
    return rows.first;
  }

  Future<bool> emailExistsExcluding(String email, {int? excludeId}) async {
    final db = await _db.db;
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

  Future<bool> phoneExistsExcluding(String phone, {int? excludeId}) async {
    final db = await _db.db;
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

  Future<bool> codeExistsExcluding(String code, {int? excludeId}) async {
    final db = await _db.db;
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

  Future<bool> customerEmailOrPhoneExists(String email, String phone) async {
    final db = await _db.db;
    final cnt = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM customers WHERE email = ? OR phone = ?',
        [email.toLowerCase().trim(), phone.trim()],
      ),
    );
    return (cnt ?? 0) > 0;
  }

  Future<int> createEmployee(EmployeeModel emp) async {
    final db = await _db.db;
    return await db.insert('employees', emp.toMap());
  }

  Future<void> updateEmployee(
    int id,
    Map<String, dynamic> data, {
    Transaction? txn,
  }) async {
    final db = txn ?? await _db.db;
    await db.update('employees', data, where: 'id = ?', whereArgs: [id]);
  }
}
