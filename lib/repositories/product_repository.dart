import '../models/product.dart';

abstract class ProductRepository {
  Future<List<Product>> getProducts();
  Future<void> addProduct(Product product);
  Future<void> updateProduct(Product product);
  Future<void> deleteProduct(String productId);
  // TODO: Add actual API calls here
}

class MockProductRepository implements ProductRepository {
  @override
  Future<List<Product>> getProducts() async {
    await Future.delayed(const Duration(milliseconds: 500));
    return [
      Product(
        id: "p1",
        name: "Classic Latte",
        type: "Coffee",
        price: 4.50,
        imageUrl:
            "https://images.unsplash.com/photo-1541167760496-1628856ab772?w=100",
        stockStatus: "In Stock",
      ),
      Product(
        id: "p2",
        name: "Hazelnut Cappuccino",
        type: "Coffee",
        price: 5.20,
        imageUrl:
            "https://images.unsplash.com/photo-1534778101976-62847782c213?w=100",
        stockStatus: "Low Stock",
      ),
      Product(
        id: "p3",
        name: "Vanilla Cold Brew",
        type: "Coffee",
        price: 5.80,
        imageUrl:
            "https://images.unsplash.com/photo-1517701604599-bb29b565090c?w=100",
        stockStatus: "In Stock",
      ),
      Product(
        id: "p4",
        name: "Caramel Frappe",
        type: "Coffee",
        price: 6.00,
        imageUrl:
            "https://images.unsplash.com/photo-1463797221720-6b07e6005bd9?w=100",
        stockStatus: "Out of Stock",
      ),
      Product(
        id: "p5",
        name: "Dark Roast Espresso",
        type: "Coffee",
        price: 3.80,
        imageUrl:
            "https://images.unsplash.com/photo-1517701550927-30cf0b11fd8c?w=100",
        stockStatus: "In Stock",
      ),
    ];
  }

  @override
  Future<void> addProduct(Product product) async {}

  @override
  Future<void> updateProduct(Product product) async {}

  @override
  Future<void> deleteProduct(String productId) async {}
}
