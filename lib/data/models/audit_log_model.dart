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
  static const customerLocked = 'customer_locked';
  static const customerUnlocked = 'customer_unlocked';
  static const customerDisabled = 'customer_disabled';
  static const customerEnabled = 'customer_enabled';
  static const systemSettingUpdated = 'system_setting_updated';
  static const employeeCreated = 'employee_created';
  static const employeeUpdated = 'employee_updated';
  static const employeeRoleChanged = 'employee_role_changed';
  static const employeeLocked = 'employee_locked';
  static const employeeUnlocked = 'employee_unlocked';
  static const employeeDisabled = 'employee_disabled';
  static const employeeEnabled = 'employee_enabled';
  static const campaignCreated = 'campaign_created';
  static const campaignUpdated = 'campaign_updated';
  static const campaignScheduled = 'campaign_scheduled';
  static const campaignSent = 'campaign_sent';
  static const campaignCancelled = 'campaign_cancelled';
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
    this.id,
    this.employeeId,
    required this.action,
    required this.entityType,
    this.entityId,
    this.details,
    required this.createdAt,
  });

  factory AuditLogModel.fromMap(Map<String, dynamic> map) {
    return AuditLogModel(
      id: map['id'] as int?,
      employeeId: map['employee_id'] as int?,
      action: map['action'] as String,
      entityType: map['entity_type'] as String,
      entityId: map['entity_id'] as int?,
      details: map['details'] as String?,
      createdAt: map['created_at'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'employee_id': employeeId,
      'action': action,
      'entity_type': entityType,
      'entity_id': entityId,
      'details': details,
      'created_at': createdAt,
    };
  }
}
