class CartItemModel {
  final int? id;
  final int cartId;
  final int productId;
  final String sizeName;
  final int sizeExtraPrice;
  final String sugarLevel;
  final String iceLevel;
  final int quantity;
  final int
  unitPrice; // effective product price at add-to-cart time (excludes size/topping extras)
  final String? note;
  final String customizationKey;

  const CartItemModel({
    this.id,
    required this.cartId,
    required this.productId,
    required this.sizeName,
    this.sizeExtraPrice = 0,
    required this.sugarLevel,
    required this.iceLevel,
    required this.quantity,
    required this.unitPrice,
    this.note,
    required this.customizationKey,
  });

  factory CartItemModel.fromMap(Map<String, dynamic> map) {
    return CartItemModel(
      id: map['id'] as int?,
      cartId: map['cart_id'] as int,
      productId: map['product_id'] as int,
      sizeName: map['size_name'] as String,
      sizeExtraPrice: (map['size_extra_price'] as int?) ?? 0,
      sugarLevel: map['sugar_level'] as String,
      iceLevel: map['ice_level'] as String,
      quantity: map['quantity'] as int,
      unitPrice: map['unit_price'] as int,
      note: map['note'] as String?,
      customizationKey: map['customization_key'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'cart_id': cartId,
      'product_id': productId,
      'size_name': sizeName,
      'size_extra_price': sizeExtraPrice,
      'sugar_level': sugarLevel,
      'ice_level': iceLevel,
      'quantity': quantity,
      'unit_price': unitPrice,
      'note': note,
      'customization_key': customizationKey,
    };
  }

  CartItemModel copyWith({
    int? id,
    int? cartId,
    int? productId,
    String? sizeName,
    int? sizeExtraPrice,
    String? sugarLevel,
    String? iceLevel,
    int? quantity,
    int? unitPrice,
    String? note,
    String? customizationKey,
  }) {
    return CartItemModel(
      id: id ?? this.id,
      cartId: cartId ?? this.cartId,
      productId: productId ?? this.productId,
      sizeName: sizeName ?? this.sizeName,
      sizeExtraPrice: sizeExtraPrice ?? this.sizeExtraPrice,
      sugarLevel: sugarLevel ?? this.sugarLevel,
      iceLevel: iceLevel ?? this.iceLevel,
      quantity: quantity ?? this.quantity,
      unitPrice: unitPrice ?? this.unitPrice,
      note: note ?? this.note,
      customizationKey: customizationKey ?? this.customizationKey,
    );
  }
}
