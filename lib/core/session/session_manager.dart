import 'package:shared_preferences/shared_preferences.dart';

/// Manages the current user session using SharedPreferences.
///
/// Stores only non-sensitive identifiers — never passwords or hashes.
class SessionManager {
  SessionManager._();

  static const _keyCustomerId = 'session_customer_id';
  static const _keyRole = 'session_role';
  static const _keyLoggedIn = 'session_logged_in';

  // ── Getters ────────────────────────────────────────────────────────────

  static Future<int?> getCustomerId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyCustomerId);
  }

  static Future<String?> getRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyRole);
  }

  static Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyLoggedIn) ?? false;
  }

  // ── Save session ───────────────────────────────────────────────────────

  static Future<void> saveSession({
    required int customerId,
    required String role,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyCustomerId, customerId);
    await prefs.setString(_keyRole, role);
    await prefs.setBool(_keyLoggedIn, true);
  }

  // ── Clear session (logout) ─────────────────────────────────────────────

  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyCustomerId);
    await prefs.remove(_keyRole);
    await prefs.setBool(_keyLoggedIn, false);
  }
}
