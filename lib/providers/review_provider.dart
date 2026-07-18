import 'package:flutter/material.dart';
import '../data/models/feedback_model.dart';
import '../data/models/product_rating_summary_model.dart';
import '../data/repositories/feedback_repository.dart';
import '../domain/services/review_service.dart';

class ReviewProvider extends ChangeNotifier {
  final FeedbackRepository _feedbackRepo = FeedbackRepository();
  final ReviewService _reviewService = ReviewService();

  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  FeedbackModel? _existingFeedback;
  Set<int> _reviewedProductIds = {};
  ProductRatingSummaryModel? _ratingSummary;
  int? _customerId;

  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  FeedbackModel? get existingFeedback => _existingFeedback;
  Set<int> get reviewedProductIds => Set.unmodifiable(_reviewedProductIds);
  ProductRatingSummaryModel? get ratingSummary => _ratingSummary;

  Future<void> loadReviewState(
    int customerId,
    int orderId,
    int productId,
  ) async {
    _customerId = customerId;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _existingFeedback = await _feedbackRepo.getFeedback(
        customerId,
        orderId,
        productId,
      );
    } catch (e) {
      _errorMessage = 'Failed to load review.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadReviewedProducts(int customerId, int orderId) async {
    _customerId = customerId;
    try {
      _reviewedProductIds = await _feedbackRepo.getReviewedProductIds(
        customerId,
        orderId,
      );
      notifyListeners();
    } catch (_) {}
  }

  Future<bool> submitReview({
    required int orderId,
    required int productId,
    required int rating,
    String? comment,
  }) async {
    if (_customerId == null) return false;
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _reviewService.submitReview(
        customerId: _customerId!,
        orderId: orderId,
        productId: productId,
        rating: rating,
        comment: comment,
      );
      _existingFeedback = await _feedbackRepo.getFeedback(
        _customerId!,
        orderId,
        productId,
      );
      _reviewedProductIds.add(productId);
      _isSubmitting = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      _isSubmitting = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> loadProductRatingSummary(int productId) async {
    try {
      _ratingSummary = await _feedbackRepo.getProductRatingSummary(productId);
      notifyListeners();
    } catch (_) {}
  }

  void reset() {
    _isLoading = false;
    _isSubmitting = false;
    _errorMessage = null;
    _existingFeedback = null;
    _reviewedProductIds = {};
    _ratingSummary = null;
    _customerId = null;
    notifyListeners();
  }
}
