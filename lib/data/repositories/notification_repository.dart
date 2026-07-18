import 'package:sqflite/sqflite.dart';
import '../../core/database/app_database.dart';
import '../models/notification_model.dart';

class NotificationRepository {
  final AppDatabase _db = AppDatabase.instance;

  Future<List<NotificationModel>> getForCustomer(
    int customerId, {
    int limit = 50,
  }) async {
    final db = await _db.db;
    final rows = await db.query(
      'notifications',
      where: 'customer_id = ?',
      whereArgs: [customerId],
      orderBy: 'created_at DESC',
      limit: limit,
    );
    return rows.map((r) => NotificationModel.fromMap(r)).toList();
  }

  Future<int> getUnreadCount(int customerId) async {
    final db = await _db.db;
    final res = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM notifications WHERE customer_id = ? AND is_read = 0',
        [customerId],
      ),
    );
    return res ?? 0;
  }

  Future<NotificationModel?> getById(int id, int customerId) async {
    final db = await _db.db;
    final rows = await db.query(
      'notifications',
      where: 'id = ? AND customer_id = ?',
      whereArgs: [id, customerId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return NotificationModel.fromMap(rows.first);
  }

  Future<void> markAsRead(int id, int customerId) async {
    final db = await _db.db;
    await db.update(
      'notifications',
      {'is_read': 1},
      where: 'id = ? AND customer_id = ?',
      whereArgs: [id, customerId],
    );
  }

  Future<void> markAllAsRead(int customerId) async {
    final db = await _db.db;
    await db.update(
      'notifications',
      {'is_read': 1},
      where: 'customer_id = ? AND is_read = 0',
      whereArgs: [customerId],
    );
  }
}
