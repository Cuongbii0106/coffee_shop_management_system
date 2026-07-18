import 'cart_item_model.dart';
import 'cart_item_topping_model.dart';

/// Aggregate combining a cart item with its product info, toppings, and availability.
class CartItemDetailModel {
  final CartItemModel cartItem;
  final String productName;
  final String? productImagePath;
  final bool isAvailable; // true if product still in_stock and category visible
  final List<CartItemToppingModel> toppings;

  const CartItemDetailModel({
    required this.cartItem,
    required this.productName,
    this.productImagePath,
    required this.isAvailable,
    required this.toppings,
  });

  int get toppingTotal =>
      toppings.fold<int>(0, (sum, t) => sum + t.toppingPrice);

  /// Full unit price including size extra and toppings.
  int get calculatedUnitPrice =>
      cartItem.unitPrice + cartItem.sizeExtraPrice + toppingTotal;

  int get lineTotal => calculatedUnitPrice * cartItem.quantity;
}
