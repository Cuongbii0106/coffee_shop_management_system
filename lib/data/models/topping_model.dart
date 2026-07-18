class ToppingModel {
  final int? id;
  final String name;
  final int price; // VND integer
  final bool isAvailable;

  const ToppingModel({
    this.id,
    required this.name,
    required this.price,
    this.isAvailable = true,
  });

  factory ToppingModel.fromMap(Map<String, dynamic> map) {
    return ToppingModel(
      id: map['id'] as int?,
      name: map['name'] as String,
      price: map['price'] as int,
      isAvailable: (map['is_available'] as int?) == 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'price': price,
      'is_available': isAvailable ? 1 : 0,
    };
  }

  ToppingModel copyWith({
    int? id,
    String? name,
    int? price,
    bool? isAvailable,
  }) {
    return ToppingModel(
      id: id ?? this.id,
      name: name ?? this.name,
      price: price ?? this.price,
      isAvailable: isAvailable ?? this.isAvailable,
    );
  }
}
