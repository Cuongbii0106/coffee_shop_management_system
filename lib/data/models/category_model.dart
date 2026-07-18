class CategoryStatus {
  CategoryStatus._();
  static const String visible = 'visible';
  static const String hidden = 'hidden';
  static const String discontinued = 'discontinued';
}

class CategoryModel {
  final int? id;
  final String name;
  final String? imagePath;
  final String status;
  final String createdAt;
  final String updatedAt;

  const CategoryModel({
    this.id,
    required this.name,
    this.imagePath,
    this.status = CategoryStatus.visible,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isVisible => status == CategoryStatus.visible;

  factory CategoryModel.fromMap(Map<String, dynamic> map) {
    return CategoryModel(
      id: map['id'] as int?,
      name: map['name'] as String,
      imagePath: map['image_path'] as String?,
      status: (map['status'] as String?) ?? CategoryStatus.visible,
      createdAt: map['created_at'] as String,
      updatedAt: map['updated_at'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'image_path': imagePath,
      'status': status,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  CategoryModel copyWith({
    int? id,
    String? name,
    String? imagePath,
    String? status,
    String? createdAt,
    String? updatedAt,
  }) {
    return CategoryModel(
      id: id ?? this.id,
      name: name ?? this.name,
      imagePath: imagePath ?? this.imagePath,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
