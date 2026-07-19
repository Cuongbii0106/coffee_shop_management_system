import 'package:sqflite/sqflite.dart';
import '../../core/database/app_database.dart';
import '../models/promotion_model.dart';

class PromotionRepository {
  final AppDatabase _db = AppDatabase.instance;

  Future<List<PromotionModel>> getAvailablePromotions() async {
    final db = await _db.db;
    final now = DateTime.now().toUtc().toIso8601String();
    final rows = await db.query(
      'promotions',
      where: 'status = ? AND start_at <= ? AND end_at >= ?',
      whereArgs: ['active', now, now],
      orderBy: 'discount_value DESC',
    );
    return rows.map((r) => PromotionModel.fromMap(r)).toList();
  }

  Future<PromotionModel?> findById(int id, {DatabaseExecutor? executor}) async {
    final db = executor ?? await _db.db;
    final rows = await db.query(
      'promotions',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return PromotionModel.fromMap(rows.first);
  }

  Future<PromotionModel?> findByCode(String code) async {
    final db = await _db.db;
    final rows = await db.query(
      'promotions',
      where: 'UPPER(code) = ?',
      whereArgs: [code.trim().toUpperCase()],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return PromotionModel.fromMap(rows.first);
  }

  Future<String?> validatePromotion(int promotionId, int subtotal) async {
    final promo = await findById(promotionId);
    if (promo == null) return 'Voucher not found.';
    if (!promo.isActive) return 'Voucher is not active.';
    if (promo.isExpired) return 'Voucher has expired.';
    if (promo.isNotStarted) return 'Voucher is not yet valid.';
    if (!promo.hasUsageRemaining) return 'Voucher usage limit reached.';
    if (subtotal < promo.minOrderValue) {
      return 'Minimum order of ${(promo.minOrderValue ~/ 1000)}k required.';
    }
    return null; // valid
  }

  Future<void> incrementUsage(int promotionId, Transaction txn) async {
    await txn.rawUpdate(
      'UPDATE promotions SET used_count = used_count + 1 WHERE id = ?',
      [promotionId],
    );
  }
}
