import 'product.dart';

class OrderItem {
  final Product product;
  final int quantity;
  final String? size;
  final String? sugarLevel;
  final String? iceLevel;
  final List<String>? toppings;
  final double price;

  OrderItem({
    required this.product,
    required this.quantity,
    this.size,
    this.sugarLevel,
    this.iceLevel,
    this.toppings,
    required this.price,
  });
}

class Order {
  final String id;
  final String status; // "New", "Preparing", "Ready", "Done"
  final String customerName;
  final String customerPhone;
  final List<OrderItem> items;
  final double total;
  final String? notes; // E.g., allergies
  final DateTime orderDate;

  Order({
    required this.id,
    required this.status,
    required this.customerName,
    required this.customerPhone,
    required this.items,
    required this.total,
    this.notes,
    required this.orderDate,
  });

  // TODO: Add fromJson and toJson methods for Spring Boot API integration later
}
