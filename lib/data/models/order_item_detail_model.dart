import 'order_item_model.dart';
import 'order_item_topping_model.dart';

class OrderItemDetailModel {
  final OrderItemModel orderItem;
  final List<OrderItemToppingModel> toppings;

  const OrderItemDetailModel({
    required this.orderItem,
    required this.toppings,
  });

  int get lineTotal => orderItem.finalUnitPrice * orderItem.quantity;

  int get toppingTotal =>
      toppings.fold<int>(0, (sum, t) => sum + t.toppingPrice);
}
