class EmployeeModel {
  final int? id;
  final int roleId;
  final String employeeCode;
  final String fullName;
  final String email;
  final String phone;
  final String passwordHash;
  final String passwordSalt;
  final String? avatarPath;
  final String status;
  final int failedLoginAttempts;
  final String? lockedAt;
  final String createdAt;
  final String updatedAt;

  // Populated by JOIN
  final String? roleName;

  const EmployeeModel({
    this.id,
    required this.roleId,
    required this.employeeCode,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.passwordHash,
    required this.passwordSalt,
    this.avatarPath,
    this.status = 'active',
    this.failedLoginAttempts = 0,
    this.lockedAt,
    required this.createdAt,
    required this.updatedAt,
    this.roleName,
  });

  bool get isActive => status == 'active';
  bool get isLocked => status == 'locked';
  bool get isDisabled => status == 'disabled';

  /// Normalized role name for authorization checks (lowercase, trimmed).
  String get normalizedRole => (roleName ?? '').trim().toLowerCase();

  /// Only 'staff' and 'admin' are supported in this release.
  /// Manager, supervisor, or any custom role is NOT supported for login.
  bool get isSupportedRole =>
      normalizedRole == 'staff' || normalizedRole == 'admin';

  bool get isStaff => normalizedRole == 'staff';
  bool get isManager => normalizedRole == 'manager';
  bool get isAdmin => normalizedRole == 'admin';

  factory EmployeeModel.fromMap(Map<String, dynamic> map) {
    return EmployeeModel(
      id: map['id'] as int?,
      roleId: map['role_id'] as int,
      employeeCode: map['employee_code'] as String,
      fullName: map['full_name'] as String,
      email: map['email'] as String,
      phone: map['phone'] as String,
      passwordHash: map['password_hash'] as String,
      passwordSalt: map['password_salt'] as String,
      avatarPath: map['avatar_path'] as String?,
      status: (map['status'] as String?) ?? 'active',
      failedLoginAttempts: (map['failed_login_attempts'] as int?) ?? 0,
      lockedAt: map['locked_at'] as String?,
      createdAt: map['created_at'] as String,
      updatedAt: map['updated_at'] as String,
      roleName: map['role_name'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'role_id': roleId,
      'employee_code': employeeCode,
      'full_name': fullName,
      'email': email.toLowerCase().trim(),
      'phone': phone.trim(),
      'password_hash': passwordHash,
      'password_salt': passwordSalt,
      'avatar_path': avatarPath,
      'status': status,
      'failed_login_attempts': failedLoginAttempts,
      'locked_at': lockedAt,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  EmployeeModel copyWith({
    int? id,
    int? roleId,
    String? employeeCode,
    String? fullName,
    String? email,
    String? phone,
    String? passwordHash,
    String? passwordSalt,
    String? avatarPath,
    String? status,
    int? failedLoginAttempts,
    String? lockedAt,
    String? createdAt,
    String? updatedAt,
    String? roleName,
  }) {
    return EmployeeModel(
      id: id ?? this.id,
      roleId: roleId ?? this.roleId,
      employeeCode: employeeCode ?? this.employeeCode,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      passwordHash: passwordHash ?? this.passwordHash,
      passwordSalt: passwordSalt ?? this.passwordSalt,
      avatarPath: avatarPath ?? this.avatarPath,
      status: status ?? this.status,
      failedLoginAttempts: failedLoginAttempts ?? this.failedLoginAttempts,
      lockedAt: lockedAt ?? this.lockedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      roleName: roleName ?? this.roleName,
    );
  }
}
