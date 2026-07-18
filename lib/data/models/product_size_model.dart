class ProductSizeModel {
  final int? id;
  final int productId;
  final String name;
  final int extraPrice; // VND integer

  const ProductSizeModel({
    this.id,
    required this.productId,
    required this.name,
    this.extraPrice = 0,
  });

  factory ProductSizeModel.fromMap(Map<String, dynamic> map) {
    return ProductSizeModel(
      id: map['id'] as int?,
      productId: map['product_id'] as int,
      name: map['name'] as String,
      extraPrice: (map['extra_price'] as int?) ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'product_id': productId,
      'name': name,
      'extra_price': extraPrice,
    };
  }

  ProductSizeModel copyWith({
    int? id,
    int? productId,
    String? name,
    int? extraPrice,
  }) {
    return ProductSizeModel(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      name: name ?? this.name,
      extraPrice: extraPrice ?? this.extraPrice,
    );
  }
}
