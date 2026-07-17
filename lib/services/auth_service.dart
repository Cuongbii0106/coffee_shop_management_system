import 'package:shared_preferences/shared_preferences.dart';
import '../database/database_helper.dart';
import '../models/user_model.dart';

class AuthService {
  static const _keyUserId = 'auth_user_id';
  static const _keyUserEmail = 'auth_user_email';
  static const _keyUserRole = 'auth_user_role';
  static const _keyUserName = 'auth_user_name';

  final _db = DatabaseHelper.instance;

  // ── Register ─────────────────────────────────────────────────────────────
  Future<AuthResult> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String role, // 'customer' | 'staff'
  }) async {
    // Validate
    if (name.trim().isEmpty) return AuthResult.error('Vui lòng nhập họ tên');
    if (!_isValidEmail(email)) return AuthResult.error('Email không hợp lệ');
    if (phone.trim().isEmpty) return AuthResult.error('Vui lòng nhập số điện thoại');
    if (password.length < 6) return AuthResult.error('Mật khẩu phải có ít nhất 6 ký tự');

    final normalizedEmail = email.toLowerCase().trim();

    // Check duplicate
    if (await _db.emailExists(normalizedEmail)) {
      return AuthResult.error('Email này đã được đăng ký');
    }

    // Create user
    final user = UserModel(
      name: name.trim(),
      email: normalizedEmail,
      phone: phone.trim(),
      passwordHash: _db.hashPassword(password),
      role: role,
      createdAt: DateTime.now(),
    );

    try {
      final id = await _db.insertUser(user);
      final savedUser = user.copyWith(id: id);
      await _saveSession(savedUser);
      return AuthResult.success(savedUser);
    } catch (e) {
      return AuthResult.error('Đăng ký thất bại. Vui lòng thử lại.');
    }
  }

  // ── Login ─────────────────────────────────────────────────────────────────
  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    if (email.trim().isEmpty) return AuthResult.error('Vui lòng nhập email');
    if (password.isEmpty) return AuthResult.error('Vui lòng nhập mật khẩu');

    final normalizedEmail = email.toLowerCase().trim();
    final user = await _db.getUserByEmail(normalizedEmail);

    if (user == null) {
      return AuthResult.error('Email hoặc mật khẩu không đúng');
    }

    final passwordHash = _db.hashPassword(password);
    if (user.passwordHash != passwordHash) {
      return AuthResult.error('Email hoặc mật khẩu không đúng');
    }

    await _saveSession(user);
    return AuthResult.success(user);
  }

  // ── Logout ────────────────────────────────────────────────────────────────
  Future<void> logout() async {
    await _clearSession();
  }

  // ── Get current session user ──────────────────────────────────────────────
  Future<UserModel?> getCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getInt(_keyUserId);
    if (userId == null) return null;

    // Re-fetch from DB to get latest data
    return await _db.getUserById(userId);
  }

  // ── Session helpers ───────────────────────────────────────────────────────
  Future<void> _saveSession(UserModel user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyUserId, user.id!);
    await prefs.setString(_keyUserEmail, user.email);
    await prefs.setString(_keyUserRole, user.role);
    await prefs.setString(_keyUserName, user.name);
  }

  Future<void> _clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyUserId);
    await prefs.remove(_keyUserEmail);
    await prefs.remove(_keyUserRole);
    await prefs.remove(_keyUserName);
  }

  // ── Validators ────────────────────────────────────────────────────────────
  bool _isValidEmail(String email) {
    return RegExp(r'^[\w\-\.]+@([\w\-]+\.)+[\w\-]{2,4}$').hasMatch(email);
  }
}

// ── Result wrapper ────────────────────────────────────────────────────────────
class AuthResult {
  final UserModel? user;
  final String? errorMessage;
  final bool isSuccess;

  const AuthResult._({this.user, this.errorMessage, required this.isSuccess});

  factory AuthResult.success(UserModel user) =>
      AuthResult._(user: user, isSuccess: true);

  factory AuthResult.error(String message) =>
      AuthResult._(errorMessage: message, isSuccess: false);
}
