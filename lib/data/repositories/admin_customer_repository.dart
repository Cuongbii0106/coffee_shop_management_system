import 'package:sqflite/sqflite.dart';
import '../../core/database/app_database.dart';

class AdminCustomerRepository {
  final AppDatabase _db = AppDatabase.instance;

  Future<List<Map<String, dynamic>>> getCustomers({
    String? keyword,
    String? status,
  }) async {
    final db = await _db.db;
    final conds = <String>[];
    final args = <dynamic>[];
    if (status != null && status != 'all') {
      conds.add('status = ?');
      args.add(status);
    }
    if (keyword != null && keyword.trim().isNotEmpty) {
      final k = '%${keyword.trim()}%';
      conds.add('(full_name LIKE ? OR email LIKE ? OR phone LIKE ?)');
      args.addAll([k, k, k]);
    }
    final where = conds.isEmpty ? '' : 'WHERE ${conds.join(' AND ')}';
    return await db.rawQuery(
      'SELECT id, full_name, phone, email, status, failed_login_attempts, locked_at, created_at FROM customers $where ORDER BY created_at DESC',
      args,
    );
  }

  Future<Map<String, dynamic>?> getById(int id) async {
    final db = await _db.db;
    final rows = await db.rawQuery(
      'SELECT id, full_name, phone, email, status, failed_login_attempts, locked_at, created_at FROM customers WHERE id = ?',
      [id],
    );
    if (rows.isEmpty) return null;
    return rows.first;
  }

  Future<int> countByStatus(String status) async {
    final db = await _db.db;
    if (status == 'all') {
      final c = Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM customers'),
      );
      return c ?? 0;
    }
    final c = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM customers WHERE status = ?', [
        status,
      ]),
    );
    return c ?? 0;
  }

  Future<void> updateStatus(
    int customerId,
    String status, {
    String? lockedAt,
    int? failedAttempts,
    Transaction? txn,
  }) async {
    final db = txn ?? await _db.db;
    final now = DateTime.now().toUtc().toIso8601String();
    final updates = <String, dynamic>{'status': status, 'updated_at': now};
    if (lockedAt != null) updates['locked_at'] = lockedAt;
    if (failedAttempts != null)
      updates['failed_login_attempts'] = failedAttempts;
    await db.update(
      'customers',
      updates,
      where: 'id = ?',
      whereArgs: [customerId],
    );
  }
}
