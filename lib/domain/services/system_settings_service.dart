import '../../core/database/app_database.dart';
import '../../data/models/audit_log_model.dart';
import '../../data/repositories/employee_repository.dart';
import '../../data/repositories/system_settings_repository.dart';

class SystemSettingsService {
  final AppDatabase _db = AppDatabase.instance;
  final EmployeeRepository _employeeRepo = EmployeeRepository();
  final SystemSettingsRepository _settingsRepo = SystemSettingsRepository();

  static const _validKeys = {'delivery_fee', 'store_open', 'maintenance_mode'};
  static const _integerKeys = {'delivery_fee'};
  static const _boolKeys = {'store_open', 'maintenance_mode'};

  Future<void> _authorizeAdmin(int employeeId) async {
    final e = await _employeeRepo.findById(employeeId);
    if (e == null || !e.isActive || !e.isAdmin)
      throw Exception('Access Denied: Admin only.');
  }

  Future<void> updateSetting({
    required int employeeId,
    required String key,
    required String value,
  }) async {
    await _authorizeAdmin(employeeId);
    if (!_validKeys.contains(key)) throw Exception('Unknown setting key.');

    String valueType;
    if (_integerKeys.contains(key)) {
      final v = int.tryParse(value);
      if (v == null) throw Exception('Value must be an integer.');
      if (key == 'delivery_fee' && v < 0)
        throw Exception('Delivery fee cannot be negative.');
      if (key == 'delivery_fee' && v > 1000000)
        throw Exception('Delivery fee too large.');
      valueType = 'integer';
    } else if (_boolKeys.contains(key)) {
      if (value != 'true' && value != 'false')
        throw Exception('Value must be true or false.');
      valueType = 'boolean';
    } else {
      throw Exception('Unsupported value type.');
    }

    final old = await _settingsRepo.getByKey(key);
    final db = await _db.db;
    await db.transaction((txn) async {
      await _settingsRepo.update(
        key: key,
        value: value,
        valueType: valueType,
        employeeId: employeeId,
        txn: txn,
      );
      await txn.insert('audit_logs', {
        'employee_id': employeeId,
        'action': AuditLogAction.systemSettingUpdated,
        'entity_type': 'system_setting',
        'entity_id': old?.id,
        'details': '$key: ${old?.value ?? 'NULL'} → $value',
        'created_at': DateTime.now().toUtc().toIso8601String(),
      });
    });
  }

  Future<int> getDeliveryFee() async {
    return await _settingsRepo.getInt('delivery_fee', fallback: 15000) ?? 15000;
  }
}
