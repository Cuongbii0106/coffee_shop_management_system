import 'order_item_detail_model.dart';
import 'order_model.dart';
import 'payment_model.dart';

class OrderDetailModel {
  final OrderModel order;
  final List<OrderItemDetailModel> items;
  final PaymentModel? payment;

  const OrderDetailModel({
    required this.order,
    required this.items,
    this.payment,
  });

  int get itemCount =>
      items.fold<int>(0, (sum, i) => sum + i.orderItem.quantity);
  int get calculatedSubtotal =>
      items.fold<int>(0, (sum, i) => sum + i.lineTotal);

  bool get canCancel => order.orderStatus == OrderStatus.pendingConfirmation;
  bool get canReview => order.orderStatus == OrderStatus.completed;
  bool get isPaid => order.paymentStatus == PaymentStatus.paid;
}
