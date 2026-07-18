import 'package:sqflite/sqflite.dart';
import '../../core/database/app_database.dart';

class StaffFeedbackRepository {
  final AppDatabase _db = AppDatabase.instance;

  Future<List<Map<String, dynamic>>> getAll({
    int? rating,
    String? keyword,
  }) async {
    final db = await _db.db;
    final conds = <String>[];
    final args = <dynamic>[];
    if (rating != null) {
      conds.add('f.rating = ?');
      args.add(rating);
    }
    if (keyword != null && keyword.trim().isNotEmpty) {
      final k = '%${keyword.trim()}%';
      conds.add(
        '(c2.full_name LIKE ? OR COALESCE(p.name, oi.product_name) LIKE ? OR o.order_code LIKE ? OR f.comment LIKE ?)',
      );
      args.addAll([k, k, k, k]);
    }
    final where = conds.isEmpty ? '' : 'WHERE ${conds.join(' AND ')}';
    return await db.rawQuery('''
      SELECT DISTINCT f.id, f.*, c2.full_name as customer_name, o.order_code,
        COALESCE(p.name, oi.product_name) as product_name
      FROM feedbacks f
      JOIN customers c2 ON f.customer_id = c2.id
      JOIN orders o ON f.order_id = o.id
      LEFT JOIN products p ON f.product_id = p.id
      LEFT JOIN order_items oi ON f.product_id = oi.product_id AND f.order_id = oi.order_id
      $where
      ORDER BY f.created_at DESC
    ''', args);
  }

  Future<Map<String, dynamic>> getRatingSummary() async {
    final db = await _db.db;
    final avg = Sqflite.firstIntValue(
      await db.rawQuery('SELECT AVG(CAST(rating AS REAL)) FROM feedbacks'),
    );
    final count = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM feedbacks'),
    );
    return {'average': avg ?? 0, 'totalCount': count ?? 0};
  }
}
