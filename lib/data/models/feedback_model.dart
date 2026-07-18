class FeedbackModel {
  final int? id;
  final int customerId;
  final int orderId;
  final int productId;
  final int rating; // 1-5
  final String? comment;
  final String? imagePath;
  final String createdAt;
  final String updatedAt;

  const FeedbackModel({
    this.id,
    required this.customerId,
    required this.orderId,
    required this.productId,
    required this.rating,
    this.comment,
    this.imagePath,
    required this.createdAt,
    required this.updatedAt,
  });

  factory FeedbackModel.fromMap(Map<String, dynamic> map) {
    return FeedbackModel(
      id: map['id'] as int?,
      customerId: map['customer_id'] as int,
      orderId: map['order_id'] as int,
      productId: map['product_id'] as int,
      rating: map['rating'] as int,
      comment: map['comment'] as String?,
      imagePath: map['image_path'] as String?,
      createdAt: map['created_at'] as String,
      updatedAt: map['updated_at'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'customer_id': customerId,
      'order_id': orderId,
      'product_id': productId,
      'rating': rating,
      'comment': comment,
      'image_path': imagePath,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  FeedbackModel copyWith({
    int? id,
    int? customerId,
    int? orderId,
    int? productId,
    int? rating,
    String? comment,
    String? imagePath,
    String? createdAt,
    String? updatedAt,
  }) {
    return FeedbackModel(
      id: id ?? this.id,
      customerId: customerId ?? this.customerId,
      orderId: orderId ?? this.orderId,
      productId: productId ?? this.productId,
      rating: rating ?? this.rating,
      comment: comment ?? this.comment,
      imagePath: imagePath ?? this.imagePath,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
