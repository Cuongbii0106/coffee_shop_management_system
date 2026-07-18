class ProductRatingSummaryModel {
  final int productId;
  final double averageRating;
  final int reviewCount;

  const ProductRatingSummaryModel({
    required this.productId,
    this.averageRating = 0,
    this.reviewCount = 0,
  });

  factory ProductRatingSummaryModel.fromMap(Map<String, dynamic> map) {
    return ProductRatingSummaryModel(
      productId: map['product_id'] as int,
      averageRating: (map['avg_rating'] as num?)?.toDouble() ?? 0,
      reviewCount: (map['review_count'] as int?) ?? 0,
    );
  }
}
