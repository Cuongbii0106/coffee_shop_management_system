class SystemSettingModel {
  final int? id;
  final String key;
  final String value;
  final String valueType;
  final String? description;
  final String createdAt;
  final String updatedAt;
  final int? updatedByEmployeeId;

  const SystemSettingModel({
    this.id,
    required this.key,
    required this.value,
    required this.valueType,
    this.description,
    required this.createdAt,
    required this.updatedAt,
    this.updatedByEmployeeId,
  });

  int? get intValue => valueType == 'integer' ? int.tryParse(value) : null;
  bool? get boolValue => valueType == 'boolean' ? (value == 'true') : null;
  double? get doubleValue =>
      valueType == 'decimal' ? double.tryParse(value) : null;
  String get stringValue => value;

  factory SystemSettingModel.fromMap(Map<String, dynamic> map) {
    return SystemSettingModel(
      id: map['id'] as int?,
      key: map['setting_key'] as String,
      value: map['setting_value'] as String,
      valueType: map['value_type'] as String,
      description: map['description'] as String?,
      createdAt: map['created_at'] as String,
      updatedAt: map['updated_at'] as String,
      updatedByEmployeeId: map['updated_by_employee_id'] as int?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'setting_key': key,
      'setting_value': value,
      'value_type': valueType,
      'description': description,
      'created_at': createdAt,
      'updated_at': updatedAt,
      'updated_by_employee_id': updatedByEmployeeId,
    };
  }
}
