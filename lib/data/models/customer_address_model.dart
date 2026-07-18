class CustomerAddressModel {
  final int? id;
  final int customerId;
  final String recipientName;
  final String phone;
  final String addressLine;
  final String? deliveryNote;
  final bool isDefault;
  final String createdAt;
  final String updatedAt;

  const CustomerAddressModel({
    this.id,
    required this.customerId,
    required this.recipientName,
    required this.phone,
    required this.addressLine,
    this.deliveryNote,
    this.isDefault = false,
    required this.createdAt,
    required this.updatedAt,
  });

  // ── fromMap ────────────────────────────────────────────────────────────

  factory CustomerAddressModel.fromMap(Map<String, dynamic> map) {
    return CustomerAddressModel(
      id: map['id'] as int?,
      customerId: map['customer_id'] as int,
      recipientName: map['recipient_name'] as String,
      phone: map['phone'] as String,
      addressLine: map['address_line'] as String,
      deliveryNote: map['delivery_note'] as String?,
      isDefault: (map['is_default'] as int?) == 1,
      createdAt: map['created_at'] as String,
      updatedAt: map['updated_at'] as String,
    );
  }

  // ── toMap ──────────────────────────────────────────────────────────────

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'customer_id': customerId,
      'recipient_name': recipientName,
      'phone': phone,
      'address_line': addressLine,
      'delivery_note': deliveryNote,
      'is_default': isDefault ? 1 : 0,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  // ── copyWith ───────────────────────────────────────────────────────────

  CustomerAddressModel copyWith({
    int? id,
    int? customerId,
    String? recipientName,
    String? phone,
    String? addressLine,
    String? deliveryNote,
    bool? isDefault,
    String? createdAt,
    String? updatedAt,
  }) {
    return CustomerAddressModel(
      id: id ?? this.id,
      customerId: customerId ?? this.customerId,
      recipientName: recipientName ?? this.recipientName,
      phone: phone ?? this.phone,
      addressLine: addressLine ?? this.addressLine,
      deliveryNote: deliveryNote ?? this.deliveryNote,
      isDefault: isDefault ?? this.isDefault,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  String toString() =>
      'CustomerAddressModel(id: $id, recipientName: $recipientName, isDefault: $isDefault)';
}
