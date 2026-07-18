import 'package:sqflite/sqflite.dart';
import '../../core/database/app_database.dart';
import '../models/employee_model.dart';

class EmployeeRepository {
  final AppDatabase _db = AppDatabase.instance;

  Future<EmployeeModel?> findByEmail(String email) async {
    final db = await _db.db;
    final rows = await db.rawQuery(
      '''
      SELECT e.*, r.name as role_name FROM employees e
      JOIN roles r ON e.role_id = r.id
      WHERE e.email = ? LIMIT 1
    ''',
      [email.toLowerCase().trim()],
    );
    if (rows.isEmpty) return null;
    return EmployeeModel.fromMap(rows.first);
  }

  Future<EmployeeModel?> findByPhone(String phone) async {
    final db = await _db.db;
    final rows = await db.rawQuery(
      '''
      SELECT e.*, r.name as role_name FROM employees e
      JOIN roles r ON e.role_id = r.id
      WHERE e.phone = ? LIMIT 1
    ''',
      [phone.trim()],
    );
    if (rows.isEmpty) return null;
    return EmployeeModel.fromMap(rows.first);
  }

  Future<EmployeeModel?> findByEmployeeCode(String code) async {
    final db = await _db.db;
    final rows = await db.rawQuery(
      '''
      SELECT e.*, r.name as role_name FROM employees e
      JOIN roles r ON e.role_id = r.id
      WHERE e.employee_code = ? LIMIT 1
    ''',
      [code.trim()],
    );
    if (rows.isEmpty) return null;
    return EmployeeModel.fromMap(rows.first);
  }

  Future<EmployeeModel?> findByEmailOrPhoneOrCode(String input) async {
    final trimmed = input.trim();
    EmployeeModel? result = await findByEmail(trimmed);
    if (result != null) return result;
    result = await findByPhone(trimmed);
    if (result != null) return result;
    return await findByEmployeeCode(trimmed);
  }

  Future<EmployeeModel?> findById(int id) async {
    final db = await _db.db;
    final rows = await db.rawQuery(
      '''
      SELECT e.*, r.name as role_name FROM employees e
      JOIN roles r ON e.role_id = r.id
      WHERE e.id = ? LIMIT 1
    ''',
      [id],
    );
    if (rows.isEmpty) return null;
    return EmployeeModel.fromMap(rows.first);
  }

  Future<bool> emailExists(String email) async {
    final db = await _db.db;
    final count = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM employees WHERE email = ?', [
        email.toLowerCase().trim(),
      ]),
    );
    return (count ?? 0) > 0;
  }

  Future<bool> phoneExists(String phone) async {
    final db = await _db.db;
    final count = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM employees WHERE phone = ?', [
        phone.trim(),
      ]),
    );
    return (count ?? 0) > 0;
  }

  Future<void> incrementFailedAttempts(int employeeId) async {
    final db = await _db.db;
    final now = DateTime.now().toUtc().toIso8601String();
    final rows = await db.rawQuery(
      'SELECT failed_login_attempts FROM employees WHERE id = ?',
      [employeeId],
    );
    if (rows.isEmpty) return;
    final current = (rows.first['failed_login_attempts'] as int?) ?? 0;
    final newCount = current + 1;
    await db.update(
      'employees',
      {
        'failed_login_attempts': newCount,
        if (newCount >= 6) 'status': 'locked',
        if (newCount >= 6) 'locked_at': now,
        'updated_at': now,
      },
      where: 'id = ?',
      whereArgs: [employeeId],
    );
  }

  Future<void> resetFailedAttempts(int employeeId) async {
    final db = await _db.db;
    await db.update(
      'employees',
      {
        'failed_login_attempts': 0,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [employeeId],
    );
  }
}
