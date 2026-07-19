import 'package:sqflite/sqflite.dart';
import '../../core/database/app_database.dart';
import '../models/system_setting_model.dart';

class SystemSettingsRepository {
  final AppDatabase _db = AppDatabase.instance;

  Future<List<SystemSettingModel>> getAll() async {
    final db = await _db.db;
    final rows = await db.query('system_settings', orderBy: 'setting_key ASC');
    return rows.map((r) => SystemSettingModel.fromMap(r)).toList();
  }

  Future<SystemSettingModel?> getByKey(
    String key, {
    DatabaseExecutor? executor,
  }) async {
    final db = executor ?? await _db.db;
    final rows = await db.query(
      'system_settings',
      where: 'setting_key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return SystemSettingModel.fromMap(rows.first);
  }

  Future<int?> getInt(
    String key, {
    int? fallback,
    DatabaseExecutor? executor,
  }) async {
    final s = await getByKey(key, executor: executor);
    return s?.intValue ?? fallback;
  }

  Future<bool?> getBool(
    String key, {
    bool? fallback,
    DatabaseExecutor? executor,
  }) async {
    final s = await getByKey(key, executor: executor);
    return s?.boolValue ?? fallback;
  }

  Future<String?> getString(
    String key, {
    String? fallback,
    DatabaseExecutor? executor,
  }) async {
    final s = await getByKey(key, executor: executor);
    return s != null ? s.stringValue : fallback;
  }

  Future<void> update({
    required String key,
    required String value,
    required String valueType,
    int? employeeId,
    required Transaction txn,
  }) async {
    final now = DateTime.now().toUtc().toIso8601String();
    final rows = await txn.query(
      'system_settings',
      where: 'setting_key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) {
      await txn.insert('system_settings', {
        'setting_key': key,
        'setting_value': value,
        'value_type': valueType,
        'updated_at': now,
        'updated_by_employee_id': employeeId,
        'created_at': now,
      });
    } else {
      await txn.update(
        'system_settings',
        {
          'setting_value': value,
          'updated_at': now,
          'updated_by_employee_id': employeeId,
        },
        where: 'setting_key = ?',
        whereArgs: [key],
      );
    }
  }
}
