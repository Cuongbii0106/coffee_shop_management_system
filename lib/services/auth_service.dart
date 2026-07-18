import '../core/security/password_hasher.dart';
import '../core/session/session_manager.dart';
import '../data/models/customer_model.dart';
import '../data/repositories/auth_repository.dart';

/// Business logic for authentication.
///
/// Coordinates between UI (Provider) → Repository → Database.
class AuthService {
  final AuthRepository _repo = AuthRepository();

  // ── Register ───────────────────────────────────────────────────────────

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
    if (await _repo.emailExists(normalizedEmail)) {
      return AuthResult.error('This email is already registered.');
    }
    if (await _repo.phoneExists(trimmedPhone)) {
      return AuthResult.error('This phone number is already registered.');
    }

    try {
      final customer = await _repo.registerCustomer(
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

    final customer = await _repo.findCustomerByEmailOrPhone(input);

    if (customer == null) {
      return AuthResult.error(
          'Incorrect Phone Number/Email or Password.');
    }

    // Check account status
    if (customer.isLocked) {
      return AuthResult.error(
          'This account has been locked. Please contact support.');
    }
    if (customer.isDisabled) {
      return AuthResult.error(
          'This account has been disabled. Please contact support.');
    }

    // Verify password
    final isValid = PasswordHasher.verifyPassword(
      password,
      customer.passwordSalt,
      customer.passwordHash,
    );

    if (!isValid) {
      await _repo.incrementFailedAttempts(customer.id!);
      return AuthResult.error(
          'Incorrect Phone Number/Email or Password.');
    }

    // Success
    await _repo.resetFailedAttempts(customer.id!);
    await SessionManager.saveSession(
      customerId: customer.id!,
      role: 'customer',
    );
    return AuthResult.success(customer);
  }

  // ── Get current user from session ──────────────────────────────────────

  Future<CustomerModel?> getCurrentUser() async {
    final id = await SessionManager.getCustomerId();
    if (id == null) return null;
    return await _repo.findById(id);
  }

  // ── Logout ─────────────────────────────────────────────────────────────

  Future<void> logout() async {
    await SessionManager.clearSession();
  }

  // ── Forgot password: check if account exists ───────────────────────────

  Future<CustomerModel?> findAccountForReset(String input) async {
    return await _repo.findCustomerByEmailOrPhone(input);
  }

  // ── Create OTP ─────────────────────────────────────────────────────────

  Future<String> createOtpForReset(CustomerModel customer) async {
    final destination = customer.email;
    return await _repo.createOtp(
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
    await _repo.resetPassword(
      customerId: customerId,
      newPassword: newPassword,
    );
  }

  // ── Validators ─────────────────────────────────────────────────────────

  bool _isValidEmail(String email) {
    return RegExp(r'^[\w\-\.]+@([\w\-]+\.)+[\w\-]{2,4}$')
        .hasMatch(email.trim());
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
