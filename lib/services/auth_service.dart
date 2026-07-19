import 'package:flutter/foundation.dart';

import '../core/security/password_hasher.dart';
import '../core/session/session_manager.dart';
import '../data/models/authenticated_account.dart';
import '../data/models/customer_model.dart';
import '../data/models/employee_model.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/employee_repository.dart';

/// Business logic for authentication.
///
/// Coordinates between UI (Provider) → Repository → Database.
class AuthService {
  final AuthRepository _customerRepo = AuthRepository();
  final EmployeeRepository _employeeRepo = EmployeeRepository();

  // ── Phase A: Identity resolution (read-only, no side effects) ────────────

  /// Resolve an identifier to Customer and/or Employee records.
  /// Never verifies passwords, never updates attempts, never saves sessions.
  /// Returns an [IdentityResult] indicating which records were found.
  Future<IdentityResult> resolveIdentity(String input) async {
    final trimmed = input.trim();

    final customer = await _customerRepo.findCustomerByEmailOrPhone(trimmed);
    final employee = await _employeeRepo.findByEmailOrPhoneOrCode(trimmed);

    debugPrint(
      '[IDENTITY_RESOLVE] input=$trimmed customerFound=${customer != null} employeeFound=${employee != null}',
    );

    return IdentityResult(
      customer: customer,
      employee: employee,
      hasConflict: customer != null && employee != null,
    );
  }

  // ── Phase B: Authenticate (password verify, side effects) ──────────────

  Future<AuthResult> register({
    required String fullName,
    required String phone,
    required String email,
    required String password,
  }) async {
    // Validate
    if (fullName.trim().isEmpty) {
      return AuthResult.error('Full Name is required.');
    }
    if (!_isValidEmail(email)) {
      return AuthResult.error('Please enter a valid email address.');
    }
    if (!_isValidPhone(phone)) {
      return AuthResult.error('Please enter a valid phone number.');
    }
    if (password.length < 8) {
      return AuthResult.error('Password must be at least 8 characters.');
    }

    final normalizedEmail = email.toLowerCase().trim();
    final trimmedPhone = phone.trim();

    // Check duplicates
    if (await _customerRepo.emailExists(normalizedEmail)) {
      return AuthResult.error('This email is already registered.');
    }
    if (await _customerRepo.phoneExists(trimmedPhone)) {
      return AuthResult.error('This phone number is already registered.');
    }
    // Cross-table: prevent Customer from using Employee email/phone
    if (await _employeeRepo.emailExists(normalizedEmail)) {
      return AuthResult.error('This email is already in use.');
    }
    if (await _employeeRepo.phoneExists(trimmedPhone)) {
      return AuthResult.error('This phone number is already in use.');
    }

    try {
      final customer = await _customerRepo.registerCustomer(
        fullName: fullName,
        phone: trimmedPhone,
        email: normalizedEmail,
        password: password,
      );
      return AuthResult.success(customer);
    } catch (e) {
      return AuthResult.error('Registration failed. Please try again.');
    }
  }

  // ── Login ──────────────────────────────────────────────────────────────

  Future<AuthResult> login({
    required String input, // email or phone
    required String password,
  }) async {
    if (input.trim().isEmpty) {
      return AuthResult.error('Please enter your email or phone number.');
    }
    if (password.isEmpty) {
      return AuthResult.error('Please enter your password.');
    }

    final customer = await _customerRepo.findCustomerByEmailOrPhone(input);

    if (customer == null) {
      return AuthResult.error('Incorrect Phone Number/Email or Password.');
    }

    // Check account status
    if (customer.isLocked) {
      return AuthResult.error(
        'This account has been locked. Please contact support.',
      );
    }
    if (customer.isDisabled) {
      return AuthResult.error(
        'This account has been disabled. Please contact support.',
      );
    }

    // Verify password
    final isValid = PasswordHasher.verifyPassword(
      password,
      customer.passwordSalt,
      customer.passwordHash,
    );

    if (!isValid) {
      await _customerRepo.incrementFailedAttempts(customer.id!);
      return AuthResult.error('Incorrect Phone Number/Email or Password.');
    }

    // Success
    await _customerRepo.resetFailedAttempts(customer.id!);
    await SessionManager.saveCustomerSession(
      customerId: customer.id!,
      role: 'customer',
    );
    return AuthResult.success(customer);
  }

  // ── Get current user from session ──────────────────────────────────────

  Future<CustomerModel?> getCurrentUser() async {
    final id = await SessionManager.getCustomerId();
    if (id == null) return null;
    return await _customerRepo.findById(id);
  }

  // ── Staff/Employee Login ───────────────────────────────────────────────

  Future<StaffAuthResult> loginEmployee({
    required String input,
    required String password,
  }) async {
    if (input.trim().isEmpty) {
      return StaffAuthResult.error(
        'Please enter your email, phone, or employee code.',
      );
    }
    if (password.isEmpty) {
      return StaffAuthResult.error('Please enter your password.');
    }

    final employee = await _employeeRepo.findByEmailOrPhoneOrCode(input);
    if (employee == null) {
      return StaffAuthResult.error('Incorrect credentials.');
    }

    if (employee.isLocked) {
      return StaffAuthResult.error('This account has been locked.');
    }
    if (employee.isDisabled) {
      return StaffAuthResult.error('This account has been disabled.');
    }

    final isValid = PasswordHasher.verifyPassword(
      password,
      employee.passwordSalt,
      employee.passwordHash,
    );

    if (!isValid) {
      await _employeeRepo.incrementFailedAttempts(employee.id!);
      return StaffAuthResult.error('Incorrect credentials.');
    }

    // ── Fail-closed: only staff and admin roles are supported ───────────
    if (!employee.isSupportedRole) {
      debugPrint(
        '[UNSUPPORTED_EMPLOYEE_ROLE] employeeId=${employee.id} role=${employee.roleName}',
      );
      // Do NOT save session for unsupported roles
      return StaffAuthResult.error(
        'This employee role is not supported. Please contact an administrator.',
      );
    }

    await _employeeRepo.resetFailedAttempts(employee.id!);
    await SessionManager.saveEmployeeSession(
      employeeId: employee.id!,
      role: employee.normalizedRole,
    );
    return StaffAuthResult.success(employee);
  }

  /// Get current user (customer) or employee from session.
  Future<AuthenticatedAccount?> getCurrentAccount() async {
    final cid = await SessionManager.getCustomerId();
    if (cid != null) {
      final c = await _customerRepo.findById(cid);
      if (c != null && c.isActive) {
        return AuthenticatedAccount.fromCustomer(c);
      }
    }
    final eid = await SessionManager.getEmployeeId();
    if (eid != null) {
      final e = await _employeeRepo.findById(eid);
      if (e != null && e.isActive) {
        return AuthenticatedAccount.fromEmployee(e);
      }
    }
    return null;
  }

  /// Get Employee from session.
  Future<EmployeeModel?> getCurrentEmployee() async {
    final eid = await SessionManager.getEmployeeId();
    if (eid == null) return null;
    return await _employeeRepo.findById(eid);
  }

  // ── Logout ─────────────────────────────────────────────────────────────

  Future<void> logout() async {
    await SessionManager.clearSession();
  }

  // ── Forgot password: check if account exists ───────────────────────────

  Future<CustomerModel?> findAccountForReset(String input) async {
    return await _customerRepo.findCustomerByEmailOrPhone(input);
  }

  // ── Create OTP ─────────────────────────────────────────────────────────

  Future<String> createOtpForReset(CustomerModel customer) async {
    final destination = customer.email;
    return await _customerRepo.createOtp(
      customerId: customer.id!,
      destination: destination,
      purpose: 'reset_password',
    );
  }

  // ── Reset password ─────────────────────────────────────────────────────

  Future<void> resetPassword({
    required int customerId,
    required String newPassword,
  }) async {
    await _customerRepo.resetPassword(
      customerId: customerId,
      newPassword: newPassword,
    );
  }

  // ── Validators ─────────────────────────────────────────────────────────

  bool _isValidEmail(String email) {
    return RegExp(
      r'^[\w\-\.]+@([\w\-]+\.)+[\w\-]{2,4}$',
    ).hasMatch(email.trim());
  }

  bool _isValidPhone(String phone) {
    // Accept international format +XXXXXXXX or plain digits (7-15)
    final trimmed = phone.trim();
    return RegExp(r'^\+?\d{7,15}$').hasMatch(trimmed);
  }
}

// ── Result wrapper ──────────────────────────────────────────────────────

class AuthResult {
  final CustomerModel? customer;
  final String? errorMessage;
  final bool isSuccess;

  const AuthResult._({
    this.customer,
    this.errorMessage,
    required this.isSuccess,
  });

  factory AuthResult.success(CustomerModel customer) =>
      AuthResult._(customer: customer, isSuccess: true);

  factory AuthResult.error(String message) =>
      AuthResult._(errorMessage: message, isSuccess: false);
}

class StaffAuthResult {
  final EmployeeModel? employee;
  final String? errorMessage;
  final bool isSuccess;

  const StaffAuthResult._({
    this.employee,
    this.errorMessage,
    required this.isSuccess,
  });

  factory StaffAuthResult.success(EmployeeModel employee) =>
      StaffAuthResult._(employee: employee, isSuccess: true);

  factory StaffAuthResult.error(String message) =>
      StaffAuthResult._(errorMessage: message, isSuccess: false);
}

/// Result of Phase A identity resolution — read-only, no side effects.
class IdentityResult {
  final CustomerModel? customer;
  final EmployeeModel? employee;
  final bool hasConflict;

  const IdentityResult({
    this.customer,
    this.employee,
    required this.hasConflict,
  });
}
