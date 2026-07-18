class CartModel {
  final int? id;
  final int customerId;
  final String createdAt;
  final String updatedAt;

  const CartModel({
    this.id,
    required this.customerId,
    required this.createdAt,
    required this.updatedAt,
  });

  factory CartModel.fromMap(Map<String, dynamic> map) {
    return CartModel(
      id: map['id'] as int?,
      customerId: map['customer_id'] as int,
      createdAt: map['created_at'] as String,
      updatedAt: map['updated_at'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'customer_id': customerId,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
}
