class CampaignStatus {
  CampaignStatus._();
  static const draft = 'draft';
  static const scheduled = 'scheduled';
  static const sent = 'sent';
  static const cancelled = 'cancelled';
}

class CampaignChannel {
  CampaignChannel._();
  static const inApp = 'in_app';
  static const email = 'email';
  static const sms = 'sms';
}

class CampaignAudience {
  CampaignAudience._();
  static const allCustomers = 'all_customers';
  static const activeCustomers = 'active_customers';
}

class CampaignModel {
  final int? id;
  final String name;
  final String title;
  final String message;
  final String channel;
  final String audience;
  final String status;
  final String? scheduledAt;
  final String? sentAt;
  final String? cancelledAt;
  final int createdByEmployeeId;
  final String createdAt;
  final String updatedAt;

  const CampaignModel({
    this.id,
    required this.name,
    required this.title,
    required this.message,
    required this.channel,
    required this.audience,
    this.status = CampaignStatus.draft,
    this.scheduledAt,
    this.sentAt,
    this.cancelledAt,
    required this.createdByEmployeeId,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isDraft => status == CampaignStatus.draft;
  bool get isEditable =>
      status == CampaignStatus.draft || status == CampaignStatus.scheduled;

  factory CampaignModel.fromMap(Map<String, dynamic> map) {
    return CampaignModel(
      id: map['id'] as int?,
      name: map['name'] as String,
      title: map['title'] as String,
      message: map['message'] as String,
      channel: map['channel'] as String,
      audience: map['audience'] as String,
      status: (map['status'] as String?) ?? CampaignStatus.draft,
      scheduledAt: map['scheduled_at'] as String?,
      sentAt: map['sent_at'] as String?,
      cancelledAt: map['cancelled_at'] as String?,
      createdByEmployeeId: map['created_by_employee_id'] as int,
      createdAt: map['created_at'] as String,
      updatedAt: map['updated_at'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'title': title,
      'message': message,
      'channel': channel,
      'audience': audience,
      'status': status,
      'scheduled_at': scheduledAt,
      'sent_at': sentAt,
      'cancelled_at': cancelledAt,
      'created_by_employee_id': createdByEmployeeId,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  CampaignModel copyWith({
    int? id,
    String? name,
    String? title,
    String? message,
    String? channel,
    String? audience,
    String? status,
    String? scheduledAt,
    String? sentAt,
    String? cancelledAt,
    int? createdByEmployeeId,
    String? createdAt,
    String? updatedAt,
  }) {
    return CampaignModel(
      id: id ?? this.id,
      name: name ?? this.name,
      title: title ?? this.title,
      message: message ?? this.message,
      channel: channel ?? this.channel,
      audience: audience ?? this.audience,
      status: status ?? this.status,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      sentAt: sentAt ?? this.sentAt,
      cancelledAt: cancelledAt ?? this.cancelledAt,
      createdByEmployeeId: createdByEmployeeId ?? this.createdByEmployeeId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
