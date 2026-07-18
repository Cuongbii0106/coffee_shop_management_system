class RoleModel {
  final int? id;
  final String name;
  final String? description;
  final String createdAt;
  final String updatedAt;

  const RoleModel({
    this.id,
    required this.name,
    this.description,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isAdmin => name == 'admin';
  bool get isManager => name == 'manager';
  bool get isStaff => name == 'staff';

  factory RoleModel.fromMap(Map<String, dynamic> map) {
    return RoleModel(
      id: map['id'] as int?,
      name: (map['name'] as String).toLowerCase(),
      description: map['description'] as String?,
      createdAt: map['created_at'] as String,
      updatedAt: map['updated_at'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name.toLowerCase(),
      'description': description,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
}
