class CartItemToppingModel {
  final int cartItemId;
  final int toppingId;
  final String toppingName;
  final int toppingPrice;

  const CartItemToppingModel({
    required this.cartItemId,
    required this.toppingId,
    required this.toppingName,
    required this.toppingPrice,
  });

  factory CartItemToppingModel.fromMap(Map<String, dynamic> map) {
    return CartItemToppingModel(
      cartItemId: map['cart_item_id'] as int,
      toppingId: map['topping_id'] as int,
      toppingName: map['topping_name'] as String,
      toppingPrice: map['topping_price'] as int,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'cart_item_id': cartItemId,
      'topping_id': toppingId,
      'topping_name': toppingName,
      'topping_price': toppingPrice,
    };
  }
}
