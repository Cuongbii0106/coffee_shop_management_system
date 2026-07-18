/// Customer status constants.
class CustomerStatus {
  CustomerStatus._();
  static const String active = 'active';
  static const String locked = 'locked';
  static const String disabled = 'disabled';

  static const List<String> all = [active, locked, disabled];
}

class CustomerModel {
  final int? id;
  final String fullName;
  final String phone;
  final String email;
  final String passwordHash;
  final String passwordSalt;
  final String? avatarPath;
  final int loyaltyPoints;
  final String status;
  final int failedLoginAttempts;
  final String? lockedAt;
  final String createdAt;
  final String updatedAt;

  const CustomerModel({
    this.id,
    required this.fullName,
    required this.phone,
    required this.email,
    required this.passwordHash,
    required this.passwordSalt,
    this.avatarPath,
    this.loyaltyPoints = 0,
    this.status = CustomerStatus.active,
    this.failedLoginAttempts = 0,
    this.lockedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  // ── Convenience ────────────────────────────────────────────────────────

  /// All CustomerModel instances have role 'customer'.
  String get role => 'customer';

  bool get isActive => status == CustomerStatus.active;
  bool get isLocked => status == CustomerStatus.locked;
  bool get isDisabled => status == CustomerStatus.disabled;

  // ── fromMap ────────────────────────────────────────────────────────────

  factory CustomerModel.fromMap(Map<String, dynamic> map) {
    return CustomerModel(
      id: map['id'] as int?,
      fullName: map['full_name'] as String,
      phone: map['phone'] as String,
      email: map['email'] as String,
      passwordHash: map['password_hash'] as String,
      passwordSalt: map['password_salt'] as String,
      avatarPath: map['avatar_path'] as String?,
      loyaltyPoints: (map['loyalty_points'] as int?) ?? 0,
      status: (map['status'] as String?) ?? CustomerStatus.active,
      failedLoginAttempts: (map['failed_login_attempts'] as int?) ?? 0,
      lockedAt: map['locked_at'] as String?,
      createdAt: map['created_at'] as String,
      updatedAt: map['updated_at'] as String,
    );
  }

  // ── toMap ──────────────────────────────────────────────────────────────

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'full_name': fullName,
      'phone': phone,
      'email': email,
      'password_hash': passwordHash,
      'password_salt': passwordSalt,
      'avatar_path': avatarPath,
      'loyalty_points': loyaltyPoints,
      'status': status,
      'failed_login_attempts': failedLoginAttempts,
      'locked_at': lockedAt,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  // ── copyWith ───────────────────────────────────────────────────────────

  CustomerModel copyWith({
    int? id,
    String? fullName,
    String? phone,
    String? email,
    String? passwordHash,
    String? passwordSalt,
    String? avatarPath,
    int? loyaltyPoints,
    String? status,
    int? failedLoginAttempts,
    String? lockedAt,
    String? createdAt,
    String? updatedAt,
  }) {
    return CustomerModel(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      passwordHash: passwordHash ?? this.passwordHash,
      passwordSalt: passwordSalt ?? this.passwordSalt,
      avatarPath: avatarPath ?? this.avatarPath,
      loyaltyPoints: loyaltyPoints ?? this.loyaltyPoints,
      status: status ?? this.status,
      failedLoginAttempts: failedLoginAttempts ?? this.failedLoginAttempts,
      lockedAt: lockedAt ?? this.lockedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  String toString() =>
      'CustomerModel(id: $id, fullName: $fullName, email: $email, status: $status)';
}
