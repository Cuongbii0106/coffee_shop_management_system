import 'package:sqflite/sqflite.dart';
import '../../core/database/app_database.dart';
import '../models/promotion_model.dart';

class StaffPromotionRepository {
  final AppDatabase _db = AppDatabase.instance;

  Future<List<PromotionModel>> getAll({String? status, String? keyword}) async {
    final db = await _db.db;
    final conds = <String>[];
    final args = <dynamic>[];
    final now = DateTime.now().toUtc().toIso8601String();
    if (status == 'active') {
      conds.add("status = 'active' AND start_at <= ? AND end_at >= ?");
      args.addAll([now, now]);
    } else if (status == 'upcoming') {
      conds.add("status = 'active' AND start_at > ?");
      args.add(now);
    } else if (status == 'expired') {
      conds.add("end_at < ?");
      args.add(now);
    } else if (status == 'inactive') {
      conds.add("status = 'inactive'");
    }
    if (keyword != null && keyword.trim().isNotEmpty) {
      final k = '%${keyword.trim()}%';
      conds.add('(code LIKE ? OR description LIKE ?)');
      args.addAll([k, k]);
    }
    final where = conds.isEmpty ? '' : 'WHERE ${conds.join(' AND ')}';
    final rows = await db.rawQuery(
      'SELECT * FROM promotions $where ORDER BY created_at DESC',
      args,
    );
    return rows.map((r) => PromotionModel.fromMap(r)).toList();
  }

  Future<bool> codeExists(String code, {int? excludeId}) async {
    final db = await _db.db;
    final c = code.trim().toUpperCase();
    if (excludeId != null) {
      final cnt = Sqflite.firstIntValue(
        await db.rawQuery(
          'SELECT COUNT(*) FROM promotions WHERE UPPER(code) = ? AND id != ?',
          [c, excludeId],
        ),
      );
      return (cnt ?? 0) > 0;
    }
    final cnt = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM promotions WHERE UPPER(code) = ?',
        [c],
      ),
    );
    return (cnt ?? 0) > 0;
  }

  Future<PromotionModel?> findById(int id) async {
    final db = await _db.db;
    final rows = await db.query(
      'promotions',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return PromotionModel.fromMap(rows.first);
  }

  Future<int> create(PromotionModel promo) async {
    final db = await _db.db;
    return await db.insert('promotions', promo.toMap());
  }

  Future<void> update(PromotionModel promo) async {
    final db = await _db.db;
    await db.update(
      'promotions',
      promo.toMap(),
      where: 'id = ?',
      whereArgs: [promo.id],
    );
  }

  Future<int> getUsageCount(int promotionId) async {
    final db = await _db.db;
    final cnt = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM orders WHERE promotion_id = ?', [
        promotionId,
      ]),
    );
    return cnt ?? 0;
  }
}
