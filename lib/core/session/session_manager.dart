import 'package:shared_preferences/shared_preferences.dart';

/// Manages the current user session using SharedPreferences.
///
/// Stores only non-sensitive identifiers — never passwords or hashes.
class SessionManager {
  SessionManager._();

  static const _keyAccountType =
      'session_account_type'; // 'customer' | 'employee'
  static const _keyUserId = 'session_user_id';
  static const _keyRole = 'session_role';
  static const _keyLoggedIn = 'session_logged_in';

  // Compatibility: old keys
  static const _keyCustomerIdLegacy = 'session_customer_id';

  // ── Getters ────────────────────────────────────────────────────────────

  static Future<int?> getCustomerId() async {
    final prefs = await SharedPreferences.getInstance();
    // Check new key first, then fallback to legacy
    final accountType = prefs.getString(_keyAccountType);
    if (accountType == 'customer') {
      return prefs.getInt(_keyUserId);
    }
    // Backward-compat: old session format
    final legacy = prefs.getInt(_keyCustomerIdLegacy);
    if (legacy != null) return legacy;
    return null;
  }

  static Future<int?> getEmployeeId() async {
    final prefs = await SharedPreferences.getInstance();
    final accountType = prefs.getString(_keyAccountType);
    if (accountType == 'employee') {
      return prefs.getInt(_keyUserId);
    }
    return null;
  }

  static Future<String?> getAccountType() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyAccountType);
  }

  static Future<String?> getRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyRole);
  }

  static Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyLoggedIn) ?? false;
  }

  // ── Save Customer session ─────────────────────────────────────────────

  static Future<void> saveCustomerSession({
    required int customerId,
    required String role,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyAccountType, 'customer');
    await prefs.setInt(_keyUserId, customerId);
    await prefs.setString(_keyRole, role);
    await prefs.setBool(_keyLoggedIn, true);
  }

  // ── Save Employee session ─────────────────────────────────────────────

  static Future<void> saveEmployeeSession({
    required int employeeId,
    required String role,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyAccountType, 'employee');
    await prefs.setInt(_keyUserId, employeeId);
    await prefs.setString(_keyRole, role);
    await prefs.setBool(_keyLoggedIn, true);
  }

  // ── Clear session (logout) ─────────────────────────────────────────────

  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyAccountType);
    await prefs.remove(_keyUserId);
    await prefs.remove(_keyRole);
    await prefs.remove(_keyCustomerIdLegacy); // clean up legacy too
    await prefs.setBool(_keyLoggedIn, false);
  }
}
