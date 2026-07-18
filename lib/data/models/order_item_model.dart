class OrderItemModel {
  final int? id;
  final int orderId;
  final int? productId;
  final String productName;
  final String? productImagePath;
  final String sizeName;
  final String sugarLevel;
  final String iceLevel;
  final int quantity;
  final int baseUnitPrice; // effective product price at order time
  final int toppingTotal;
  final int finalUnitPrice; // baseUnitPrice + sizeExtra + toppingTotal
  final String? note;

  const OrderItemModel({
    this.id,
    required this.orderId,
    this.productId,
    required this.productName,
    this.productImagePath,
    required this.sizeName,
    required this.sugarLevel,
    required this.iceLevel,
    required this.quantity,
    required this.baseUnitPrice,
    this.toppingTotal = 0,
    required this.finalUnitPrice,
    this.note,
  });

  int get lineTotal => finalUnitPrice * quantity;

  factory OrderItemModel.fromMap(Map<String, dynamic> map) {
    return OrderItemModel(
      id: map['id'] as int?,
      orderId: map['order_id'] as int,
      productId: map['product_id'] as int?,
      productName: map['product_name'] as String,
      productImagePath: map['product_image_path'] as String?,
      sizeName: map['size_name'] as String,
      sugarLevel: map['sugar_level'] as String,
      iceLevel: map['ice_level'] as String,
      quantity: map['quantity'] as int,
      baseUnitPrice: map['base_unit_price'] as int,
      toppingTotal: (map['topping_total'] as int?) ?? 0,
      finalUnitPrice: map['final_unit_price'] as int,
      note: map['note'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'order_id': orderId,
      'product_id': productId,
      'product_name': productName,
      'product_image_path': productImagePath,
      'size_name': sizeName,
      'sugar_level': sugarLevel,
      'ice_level': iceLevel,
      'quantity': quantity,
      'base_unit_price': baseUnitPrice,
      'topping_total': toppingTotal,
      'final_unit_price': finalUnitPrice,
      'note': note,
    };
  }
}
