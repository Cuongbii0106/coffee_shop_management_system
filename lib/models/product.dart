class Product {
  final String id;
  final String name;
  final String type; // e.g. "Coffee", "Non-Coffee", "Food"
  final double price;
  final String imageUrl;
  final String stockStatus; // e.g. "In Stock", "Low Stock", "Out of Stock"

  Product({
    required this.id,
    required this.name,
    required this.type,
    required this.price,
    required this.imageUrl,
    required this.stockStatus,
  });

  // TODO: Add fromJson and toJson methods for Spring Boot API integration later
}
