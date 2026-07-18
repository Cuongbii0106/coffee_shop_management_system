import '../../core/database/app_database.dart';
import '../../data/repositories/feedback_repository.dart';
import '../../data/repositories/order_repository.dart';

class ReviewService {
  final AppDatabase _db = AppDatabase.instance;
  final OrderRepository _orderRepo = OrderRepository();
  final FeedbackRepository _feedbackRepo = FeedbackRepository();

  /// Submit a review. Returns the new feedback ID on success.
  Future<int> submitReview({
    required int customerId,
    required int orderId,
    required int productId,
    required int rating,
    String? comment,
  }) async {
    if (rating < 1 || rating > 5) throw Exception('Rating must be 1-5.');

    final db = await _db.db;
    return await db.transaction((txn) async {
      // 1. Verify customer
      final cust = await txn.query(
        'customers',
        where: 'id = ? AND status = ?',
        whereArgs: [customerId, 'active'],
        limit: 1,
      );
      if (cust.isEmpty) throw Exception('Account not available.');

      // 2. Verify order ownership + status
      final order = await _orderRepo.getById(orderId, customerId);
      if (order == null) throw Exception('Order not found.');
      if (order.orderStatus != 'completed') {
        throw Exception('You can only review products from completed orders.');
      }

      // 3. Verify product exists in order
      final items = await txn.query(
        'order_items',
        where: 'order_id = ? AND product_id = ?',
        whereArgs: [orderId, productId],
        limit: 1,
      );
      if (items.isEmpty) throw Exception('Product not found in this order.');

      // 4. Check duplicate
      final alreadyReviewed = await _feedbackRepo.hasReviewed(
        customerId,
        orderId,
        productId,
      );
      if (alreadyReviewed) {
        throw Exception('You have already reviewed this product.');
      }

      // 5. Insert
      final now = DateTime.now().toUtc().toIso8601String();
      final id = await txn.insert('feedbacks', {
        'customer_id': customerId,
        'order_id': orderId,
        'product_id': productId,
        'rating': rating,
        'comment': comment?.trim().isEmpty == true ? null : comment?.trim(),
        'created_at': now,
        'updated_at': now,
      });

      return id;
    });
  }
}
