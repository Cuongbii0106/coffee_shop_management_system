import '../../core/database/app_database.dart';

class AuditLogRepository {
  final AppDatabase _db = AppDatabase.instance;

  Future<void> insert({
    required int? employeeId, required String action,
    required String entityType, int? entityId, String? details,
  }) async {
    final db = await _db.db;
    await db.insert('audit_logs', {
      'employee_id': employeeId, 'action': action,
      'entity_type': entityType, 'entity_id': entityId,
      'details': details,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
  }
}
