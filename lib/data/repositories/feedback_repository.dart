import 'package:sqflite/sqflite.dart';
import '../../core/database/app_database.dart';
import '../models/feedback_model.dart';
import '../models/product_rating_summary_model.dart';

class FeedbackRepository {
  final AppDatabase _db = AppDatabase.instance;

  Future<bool> hasReviewed(int customerId, int orderId, int productId) async {
    final db = await _db.db;
    final count = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM feedbacks WHERE customer_id = ? AND order_id = ? AND product_id = ?',
        [customerId, orderId, productId],
      ),
    );
    return (count ?? 0) > 0;
  }

  Future<FeedbackModel?> getFeedback(
    int customerId,
    int orderId,
    int productId,
  ) async {
    final db = await _db.db;
    final rows = await db.query(
      'feedbacks',
      where: 'customer_id = ? AND order_id = ? AND product_id = ?',
      whereArgs: [customerId, orderId, productId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return FeedbackModel.fromMap(rows.first);
  }

  Future<Set<int>> getReviewedProductIds(int customerId, int orderId) async {
    final db = await _db.db;
    final rows = await db.rawQuery(
      'SELECT DISTINCT product_id FROM feedbacks WHERE customer_id = ? AND order_id = ?',
      [customerId, orderId],
    );
    return rows.map((r) => r['product_id'] as int).toSet();
  }

  /// Returns distinct product IDs from order_items that can be reviewed.
  Future<List<int>> getReviewableProductIds(int customerId, int orderId) async {
    final db = await _db.db;
    final rows = await db.rawQuery(
      '''
      SELECT DISTINCT oi.product_id FROM order_items oi
      JOIN orders o ON oi.order_id = o.id
      WHERE o.id = ? AND o.customer_id = ? AND o.order_status = 'completed'
    ''',
      [orderId, customerId],
    );
    return rows.map((r) => r['product_id'] as int).toList();
  }

  Future<int> createFeedback(FeedbackModel feedback) async {
    final db = await _db.db;
    return await db.insert(
      'feedbacks',
      feedback.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<ProductRatingSummaryModel> getProductRatingSummary(
    int productId,
  ) async {
    final db = await _db.db;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) as review_count, AVG(CAST(rating AS REAL)) as avg_rating FROM feedbacks WHERE product_id = ?',
      [productId],
    );
    if (rows.isEmpty) return ProductRatingSummaryModel(productId: productId);
    return ProductRatingSummaryModel.fromMap({
      'product_id': productId,
      ...rows.first,
    });
  }
}
