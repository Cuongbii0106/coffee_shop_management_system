import 'package:sqflite/sqflite.dart';
import '../../core/database/app_database.dart';
import '../../data/models/audit_log_model.dart';
import '../../data/models/promotion_model.dart';
import '../../data/repositories/employee_repository.dart';
import '../../data/repositories/staff_promotion_repository.dart';

class StaffPromotionService {
  final AppDatabase _db = AppDatabase.instance;
  final EmployeeRepository _employeeRepo = EmployeeRepository();
  final StaffPromotionRepository _promoRepo = StaffPromotionRepository();

  Future<void> _authorize(int employeeId) async {
    final e = await _employeeRepo.findById(employeeId);
    if (e == null ||
        !e.isActive ||
        (!e.isStaff && !e.isManager && !e.isAdmin)) {
      throw Exception('Access Denied.');
    }
  }

  String _now() => DateTime.now().toUtc().toIso8601String();

  Future<void> _auditLog({
    required int? eid,
    required String action,
    required int? entityId,
    String? details,
    required Transaction txn,
  }) async {
    await txn.insert('audit_logs', {
      'employee_id': eid,
      'action': action,
      'entity_type': 'promotion',
      'entity_id': entityId,
      'details': details,
      'created_at': _now(),
    });
  }

  Future<int> createPromotion({
    required int employeeId,
    required String code,
    required String title,
    String? description,
    required String discountType,
    required int discountValue,
    int minOrderValue = 0,
    int? maxDiscount,
    required DateTime startAt,
    required DateTime endAt,
    int? usageLimit,
    bool active = true,
  }) async {
    await _authorize(employeeId);
    final c = code.trim().toUpperCase();
    if (c.isEmpty) throw Exception('Code is required.');
    if (await _promoRepo.codeExists(c)) throw Exception('Code already exists.');
    if (discountValue <= 0) throw Exception('Discount value must be > 0.');
    if (discountType == 'percentage' && discountValue > 100)
      throw Exception('Percentage must be 1-100.');
    if (minOrderValue < 0)
      throw Exception('Minimum order value cannot be negative.');
    if (maxDiscount != null &&
        (discountType != 'percentage' || maxDiscount <= 0)) {
      throw Exception('Max discount only for percentage type and must be > 0.');
    }
    if (startAt.isAfter(endAt))
      throw Exception('Start date must be before end date.');
    if (usageLimit != null && usageLimit <= 0)
      throw Exception('Usage limit must be > 0.');

    final db = await _db.db;
    return await db.transaction((txn) async {
      final promo = PromotionModel(
        code: c,
        title: title.trim(),
        description: description?.trim(),
        discountType: discountType,
        discountValue: discountValue,
        minOrderValue: minOrderValue,
        maxDiscount: maxDiscount,
        startAt: startAt.toUtc().toIso8601String(),
        endAt: endAt.toUtc().toIso8601String(),
        usageLimit: usageLimit,
        usedCount: 0,
        status: active ? 'active' : 'inactive',
      );
      final id = await txn.insert('promotions', promo.toMap());
      await _auditLog(
        eid: employeeId,
        action: AuditLogAction.promotionCreated,
        entityId: id,
        details: 'Code: $c',
        txn: txn,
      );
      return id;
    });
  }

  Future<void> updatePromotion({
    required int employeeId,
    required int promotionId,
    required String code,
    required String title,
    String? description,
    required String discountType,
    required int discountValue,
    int minOrderValue = 0,
    int? maxDiscount,
    required DateTime startAt,
    required DateTime endAt,
    int? usageLimit,
    bool active = true,
  }) async {
    await _authorize(employeeId);
    final existing = await _promoRepo.findById(promotionId);
    if (existing == null) throw Exception('Promotion not found.');
    final c = code.trim().toUpperCase();
    if (c.isEmpty) throw Exception('Code is required.');
    if (await _promoRepo.codeExists(c, excludeId: promotionId))
      throw Exception('Code already exists.');
    if (discountValue <= 0) throw Exception('Discount value must be > 0.');
    if (discountType == 'percentage' && discountValue > 100)
      throw Exception('Percentage must be 1-100.');
    if (minOrderValue < 0)
      throw Exception('Minimum order value cannot be negative.');
    if (maxDiscount != null &&
        (discountType != 'percentage' || maxDiscount <= 0)) {
      throw Exception('Max discount only for percentage type and must be > 0.');
    }
    if (startAt.isAfter(endAt))
      throw Exception('Start date must be before end date.');
    if (usageLimit != null && usageLimit <= 0)
      throw Exception('Usage limit must be > 0.');
    if (usageLimit != null && usageLimit < existing.usedCount) {
      throw Exception(
        'Usage limit cannot be less than current used count (${existing.usedCount}).',
      );
    }

    final db = await _db.db;
    await db.transaction((txn) async {
      final updated = existing.copyWith(
        code: c,
        title: title.trim(),
        description: description?.trim(),
        discountType: discountType,
        discountValue: discountValue,
        minOrderValue: minOrderValue,
        maxDiscount: maxDiscount,
        startAt: startAt.toUtc().toIso8601String(),
        endAt: endAt.toUtc().toIso8601String(),
        usageLimit: usageLimit,
        status: active ? 'active' : 'inactive',
      );
      await txn.update(
        'promotions',
        updated.toMap(),
        where: 'id = ?',
        whereArgs: [promotionId],
      );
      await _auditLog(
        eid: employeeId,
        action: AuditLogAction.promotionUpdated,
        entityId: promotionId,
        details: 'Code: $c',
        txn: txn,
      );
    });
  }

  Future<void> setActive({
    required int employeeId,
    required int promotionId,
    required bool active,
  }) async {
    await _authorize(employeeId);
    final promo = await _promoRepo.findById(promotionId);
    if (promo == null) throw Exception('Promotion not found.');
    final newStatus = active ? 'active' : 'inactive';
    if (active && promo.isExpired)
      throw Exception('Cannot activate an expired promotion.');
    final db = await _db.db;
    await db.transaction((txn) async {
      await txn.update(
        'promotions',
        {'status': newStatus},
        where: 'id = ?',
        whereArgs: [promotionId],
      );
      await _auditLog(
        eid: employeeId,
        action: active
            ? AuditLogAction.promotionActivated
            : AuditLogAction.promotionDeactivated,
        entityId: promotionId,
        details: 'Status: $newStatus',
        txn: txn,
      );
    });
  }
}
