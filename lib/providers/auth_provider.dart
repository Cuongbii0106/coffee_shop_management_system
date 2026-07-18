import 'package:flutter/material.dart';
import '../core/session/session_manager.dart';
import '../data/models/customer_model.dart';
import '../data/repositories/customer_repository.dart';
import '../services/auth_service.dart';

/// Manages authentication state for the entire app.
///
/// Used by AuthGate to decide which screen to show.
class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final CustomerRepository _customerRepo = CustomerRepository();

  CustomerModel? _currentUser;
  bool _isLoading = false;
  bool _isInitializing = true;
  String? _errorMessage;

  CustomerModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  bool get isInitializing => _isInitializing;
  bool get isLoggedIn => _currentUser != null;
  String? get errorMessage => _errorMessage;

  // ── Initialize (auto-login from saved session) ─────────────────────────

  Future<void> initialize() async {
    _setLoading(true);
    try {
      final customerId = await SessionManager.getCustomerId();
      if (customerId != null) {
        final customer = await _customerRepo.findById(customerId);
        if (customer != null && customer.isActive) {
          _currentUser = customer;
        } else {
          // Customer deleted, locked, or disabled — clear session
          await SessionManager.clearSession();
          _currentUser = null;
        }
      }
    } catch (_) {
      _currentUser = null;
    } finally {
      _isInitializing = false;
      _setLoading(false);
    }
  }

  // ── Refresh current user from DB ───────────────────────────────────────

  Future<void> refreshUser() async {
    if (_currentUser == null) return;
    final fresh = await _customerRepo.findById(_currentUser!.id!);
    if (fresh != null) {
      _currentUser = fresh;
      notifyListeners();
    }
  }

  // ── Login (email or phone) ─────────────────────────────────────────────

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    _clearError();

    final result = await _authService.login(
      input: email,
      password: password,
    );

    if (result.isSuccess) {
      _currentUser = result.customer;
      _setLoading(false);
      return true;
    } else {
      _errorMessage = result.errorMessage;
      _setLoading(false);
      return false;
    }
  }

  // ── Register ───────────────────────────────────────────────────────────

  Future<bool> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String role,
  }) async {
    _setLoading(true);
    _clearError();

    final result = await _authService.register(
      fullName: name,
      email: email,
      phone: phone,
      password: password,
    );

    if (result.isSuccess) {
      _setLoading(false);
      return true;
    } else {
      _errorMessage = result.errorMessage;
      _setLoading(false);
      return false;
    }
  }

  // ── Logout ─────────────────────────────────────────────────────────────

  Future<void> logout() async {
    _setLoading(true);
    await _authService.logout();
    _currentUser = null;
    _setLoading(false);
  }

  // ── Helpers ────────────────────────────────────────────────────────────

  void clearError() => _clearError();

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
