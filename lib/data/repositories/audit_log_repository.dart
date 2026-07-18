import '../../core/database/app_database.dart';

class AuditLogRepository {
  final AppDatabase _db = AppDatabase.instance;

  Future<void> insert({
    required int? employeeId,
    required String action,
    required String entityType,
    int? entityId,
    String? details,
  }) async {
    final db = await _db.db;
    await db.insert('audit_logs', {
      'employee_id': employeeId,
      'action': action,
      'entity_type': entityType,
      'entity_id': entityId,
      'details': details,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<List<Map<String, dynamic>>> list({
    String? action,
    String? keyword,
    int limit = 100,
    int offset = 0,
  }) async {
    final db = await _db.db;
    final conds = <String>[];
    final args = <dynamic>[];
    if (action != null) {
      conds.add('a.action = ?');
      args.add(action);
    }
    if (keyword != null && keyword.trim().isNotEmpty) {
      final k = '%${keyword.trim()}%';
      conds.add(
        '(e.full_name LIKE ? OR e.employee_code LIKE ? OR a.entity_type LIKE ? OR CAST(a.entity_id AS TEXT) LIKE ? OR a.details LIKE ?)',
      );
      args.addAll([k, k, k, k, k]);
    }
    final where = conds.isEmpty ? '' : 'WHERE ${conds.join(' AND ')}';
    return await db.rawQuery(
      'SELECT a.*, e.full_name as actor_name, e.employee_code as actor_code FROM audit_logs a LEFT JOIN employees e ON a.employee_id = e.id $where ORDER BY a.created_at DESC LIMIT ? OFFSET ?',
      [...args, limit, offset],
    );
  }

  Future<List<String>> getDistinctActions() async {
    final db = await _db.db;
    final rows = await db.rawQuery(
      'SELECT DISTINCT action FROM audit_logs ORDER BY action',
    );
    return rows.map((r) => r['action'] as String).toList();
  }
}
