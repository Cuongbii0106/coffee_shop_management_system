import '../models/order.dart';
import '../models/product.dart';

abstract class OrderRepository {
  Future<List<Order>> getOrders();
  Future<void> updateOrderStatus(String orderId, String newStatus);
  // TODO: Add actual API call definitions here
}

class MockOrderRepository implements OrderRepository {
  @override
  Future<List<Order>> getOrders() async {
    // Return dummy data for UI display
    await Future.delayed(const Duration(milliseconds: 500));
    return [
      Order(
        id: "BM-0852",
        status: "New",
        customerName: "John Davidson",
        customerPhone: "+1 234 567 8910",
        items: [
          OrderItem(
            product: Product(
              id: "p1",
              name: "Classic Latte",
              type: "Coffee",
              price: 5.50,
              imageUrl:
                  "https://images.unsplash.com/photo-1541167760496-1628856ab772?w=100",
              stockStatus: "In Stock",
            ),
            quantity: 1,
            size: "Large",
            sugarLevel: "Less sugar",
            toppings: ["No topping"],
            price: 5.50,
          ),
          OrderItem(
            product: Product(
              id: "p2",
              name: "Hazelnut Cappuccino",
              type: "Coffee",
              price: 6.20,
              imageUrl:
                  "https://images.unsplash.com/photo-1534778101976-62847782c213?w=100",
              stockStatus: "Low Stock",
            ),
            quantity: 1,
            size: "Medium",
            sugarLevel: "Normal",
            toppings: ["Boba"],
            price: 6.20,
          ),
        ],
        total: 11.70,
        notes: "No nuts, please. Customer has allergy.",
        orderDate: DateTime.now().subtract(const Duration(minutes: 2)),
      ),
      Order(
        id: "BM-0851",
        status: "Preparing",
        customerName: "Emma W.",
        customerPhone: "+1 234 567 8911",
        items: [
          OrderItem(
            product: Product(
              id: "p3",
              name: "Vanilla Cold Brew",
              type: "Coffee",
              price: 5.80,
              imageUrl:
                  "https://images.unsplash.com/photo-1517701604599-bb29b565090c?w=100",
              stockStatus: "In Stock",
            ),
            quantity: 3,
            price: 18.50,
          ),
        ],
        total: 18.50,
        orderDate: DateTime.now().subtract(const Duration(minutes: 8)),
      ),
      Order(
        id: "BM-0850",
        status: "Ready",
        customerName: "Mike R.",
        customerPhone: "+1 234 567 8912",
        items: [
          OrderItem(
            product: Product(
              id: "p4",
              name: "Dark Roast Espresso",
              type: "Coffee",
              price: 5.20,
              imageUrl:
                  "https://images.unsplash.com/photo-1517701550927-30cf0b11fd8c?w=100",
              stockStatus: "In Stock",
            ),
            quantity: 1,
            price: 5.20,
          ),
        ],
        total: 5.20,
        orderDate: DateTime.now().subtract(const Duration(minutes: 12)),
      ),
    ];
  }

  @override
  Future<void> updateOrderStatus(String orderId, String newStatus) async {
    // Dummy delay for API simulation
    await Future.delayed(const Duration(milliseconds: 300));
  }
}
