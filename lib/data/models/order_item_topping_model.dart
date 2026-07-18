class OrderItemToppingModel {
  final int orderItemId;
  final String toppingName;
  final int toppingPrice;

  const OrderItemToppingModel({
    required this.orderItemId,
    required this.toppingName,
    required this.toppingPrice,
  });

  factory OrderItemToppingModel.fromMap(Map<String, dynamic> map) {
    return OrderItemToppingModel(
      orderItemId: map['order_item_id'] as int,
      toppingName: map['topping_name'] as String,
      toppingPrice: map['topping_price'] as int,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'order_item_id': orderItemId,
      'topping_name': toppingName,
      'topping_price': toppingPrice,
    };
  }
}
