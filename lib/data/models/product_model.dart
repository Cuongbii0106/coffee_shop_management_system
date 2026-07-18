class AvailabilityStatus {
  AvailabilityStatus._();
  static const String inStock = 'in_stock';
  static const String outOfStock = 'out_of_stock';
  static const String hidden = 'hidden';
  static const String discontinued = 'discontinued';
}

class ProductModel {
  final int? id;
  final int categoryId;
  final String name;
  final String? description;
  final String? imagePath;
  final int basePrice; // VND integer
  final int? promotionalPrice; // VND integer, null if no promo
  final bool isBestSeller;
  final bool isFeatured;
  final String availabilityStatus;
  final String createdAt;
  final String updatedAt;

  const ProductModel({
    this.id,
    required this.categoryId,
    required this.name,
    this.description,
    this.imagePath,
    required this.basePrice,
    this.promotionalPrice,
    this.isBestSeller = false,
    this.isFeatured = false,
    this.availabilityStatus = AvailabilityStatus.inStock,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Price the customer actually pays.
  /// Use promotionalPrice if it is set, non-negative, and less than basePrice.
  int get effectivePrice {
    if (promotionalPrice != null &&
        promotionalPrice! >= 0 &&
        promotionalPrice! < basePrice) {
      return promotionalPrice!;
    }
    return basePrice;
  }

  bool get isInStock => availabilityStatus == AvailabilityStatus.inStock;
  bool get isOutOfStock => availabilityStatus == AvailabilityStatus.outOfStock;
  bool get isVisible =>
      availabilityStatus != AvailabilityStatus.hidden &&
      availabilityStatus != AvailabilityStatus.discontinued;

  // ── fromMap ────────────────────────────────────────────────────────────

  factory ProductModel.fromMap(Map<String, dynamic> map) {
    return ProductModel(
      id: map['id'] as int?,
      categoryId: map['category_id'] as int,
      name: map['name'] as String,
      description: map['description'] as String?,
      imagePath: map['image_path'] as String?,
      basePrice: map['base_price'] as int,
      promotionalPrice: map['promotional_price'] as int?,
      isBestSeller: (map['is_best_seller'] as int?) == 1,
      isFeatured: (map['is_featured'] as int?) == 1,
      availabilityStatus: (map['availability_status'] as String?) ??
          AvailabilityStatus.inStock,
      createdAt: map['created_at'] as String,
      updatedAt: map['updated_at'] as String,
    );
  }

  // ── toMap ──────────────────────────────────────────────────────────────

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'category_id': categoryId,
      'name': name,
      'description': description,
      'image_path': imagePath,
      'base_price': basePrice,
      'promotional_price': promotionalPrice,
      'is_best_seller': isBestSeller ? 1 : 0,
      'is_featured': isFeatured ? 1 : 0,
      'availability_status': availabilityStatus,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  // ── copyWith ───────────────────────────────────────────────────────────

  ProductModel copyWith({
    int? id,
    int? categoryId,
    String? name,
    String? description,
    String? imagePath,
    int? basePrice,
    int? promotionalPrice,
    bool? isBestSeller,
    bool? isFeatured,
    String? availabilityStatus,
    String? createdAt,
    String? updatedAt,
  }) {
    return ProductModel(
      id: id ?? this.id,
      categoryId: categoryId ?? this.categoryId,
      name: name ?? this.name,
      description: description ?? this.description,
      imagePath: imagePath ?? this.imagePath,
      basePrice: basePrice ?? this.basePrice,
      promotionalPrice: promotionalPrice ?? this.promotionalPrice,
      isBestSeller: isBestSeller ?? this.isBestSeller,
      isFeatured: isFeatured ?? this.isFeatured,
      availabilityStatus: availabilityStatus ?? this.availabilityStatus,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  String toString() =>
      'ProductModel(id: $id, name: $name, price: $effectivePrice)';
}
