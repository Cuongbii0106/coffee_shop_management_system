class AuditLogAction {
  AuditLogAction._();
  static const categoryCreated = 'category_created';
  static const categoryUpdated = 'category_updated';
  static const categoryStatusChanged = 'category_status_changed';
  static const productCreated = 'product_created';
  static const productUpdated = 'product_updated';
  static const productAvailabilityChanged = 'product_availability_changed';
  static const productDiscontinued = 'product_discontinued';
  static const promotionCreated = 'promotion_created';
  static const promotionUpdated = 'promotion_updated';
  static const promotionActivated = 'promotion_activated';
  static const promotionDeactivated = 'promotion_deactivated';
}

class AuditLogModel {
  final int? id;
  final int? employeeId;
  final String action;
  final String entityType;
  final int? entityId;
  final String? details;
  final String createdAt;

  const AuditLogModel({
    this.id, this.employeeId, required this.action,
    required this.entityType, this.entityId, this.details,
    required this.createdAt,
  });

  factory AuditLogModel.fromMap(Map<String, dynamic> map) {
    return AuditLogModel(
      id: map['id'] as int?, employeeId: map['employee_id'] as int?,
      action: map['action'] as String, entityType: map['entity_type'] as String,
      entityId: map['entity_id'] as int?, details: map['details'] as String?,
      createdAt: map['created_at'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id, 'employee_id': employeeId,
      'action': action, 'entity_type': entityType, 'entity_id': entityId,
      'details': details, 'created_at': createdAt,
    };
  }
}
