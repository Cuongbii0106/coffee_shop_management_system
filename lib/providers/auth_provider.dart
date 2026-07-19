import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../core/session/session_manager.dart';
import '../data/models/customer_model.dart';
import '../data/models/employee_model.dart';
import '../data/repositories/customer_repository.dart';
import '../data/repositories/employee_repository.dart';
import '../services/auth_service.dart';

/// Manages authentication state for the entire app.
///
/// Used by AuthGate to decide which screen to show.
class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final CustomerRepository _customerRepo = CustomerRepository();
  final EmployeeRepository _employeeRepo = EmployeeRepository();

  CustomerModel? _currentUser;
  EmployeeModel? _currentEmployee;
  String _accountType = ''; // 'customer' | 'employee'
  String _currentRole = '';
  bool _isLoading = false;
  bool _isInitializing = true;
  String? _errorMessage;

  CustomerModel? get currentUser => _currentUser;
  EmployeeModel? get currentEmployee => _currentEmployee;
  String get accountType => _accountType;
  String get currentRole => _currentRole;
  bool get isLoading => _isLoading;
  bool get isInitializing => _isInitializing;
  bool get isLoggedIn => _currentUser != null || _currentEmployee != null;
  bool get isCustomer => _accountType == 'customer';
  bool get isStaff => _accountType == 'employee' && _currentRole == 'staff';
  bool get isAdmin => _accountType == 'employee' && _currentRole == 'admin';
  String get displayName =>
      _currentUser?.fullName ?? _currentEmployee?.fullName ?? '';
  String? get errorMessage => _errorMessage;

  // ── Initialize (auto-login from saved session) ─────────────────────────

  Future<void> initialize() async {
    _setLoading(true);
    try {
      final accountType = await SessionManager.getAccountType();
      if (accountType == 'employee') {
        final eid = await SessionManager.getEmployeeId();
        if (eid != null) {
          final employee = await _employeeRepo.findById(eid);
          if (employee != null &&
              employee.isActive &&
              employee.isSupportedRole) {
            _currentEmployee = employee;
            _accountType = 'employee';
            _currentRole = employee.normalizedRole;
          } else {
            if (employee != null && !employee.isSupportedRole) {
              debugPrint(
                '[UNSUPPORTED_EMPLOYEE_ROLE] employeeId=${employee.id} role=${employee.roleName}',
              );
            }
            await SessionManager.clearSession();
          }
        }
      } else {
        // customer or legacy
        final cid = await SessionManager.getCustomerId();
        if (cid != null) {
          final customer = await _customerRepo.findById(cid);
          if (customer != null && customer.isActive) {
            _currentUser = customer;
            _accountType = 'customer';
            _currentRole = 'customer';
          } else {
            await SessionManager.clearSession();
          }
        }
      }
    } catch (_) {
      // ignore
    } finally {
      _isInitializing = false;
      _setLoading(false);
    }
  }

  Future<void> refreshUser() async {
    if (_currentUser != null) {
      final fresh = await _customerRepo.findById(_currentUser!.id!);
      if (fresh != null) {
        _currentUser = fresh;
        notifyListeners();
      }
    }
    if (_currentEmployee != null) {
      final fresh = await _employeeRepo.findById(_currentEmployee!.id!);
      if (fresh != null) {
        _currentEmployee = fresh;
        _currentRole = fresh.normalizedRole;
        notifyListeners();
      }
    }
  }

  // ── Login (two-phase: Phase A resolve → Phase B authenticate) ──────────

  Future<bool> login({required String email, required String password}) async {
    _setLoading(true);
    _clearError();

    // Clear stale state — prevents cross-contamination
    _currentUser = null;
    _currentEmployee = null;
    _accountType = '';
    _currentRole = '';
    // Also clear any partial session from a previous failed attempt
    await SessionManager.clearSession();

    // ── Phase A: identity resolution (read-only, no side effects) ─────
    debugPrint('[LOGIN_PHASE_A]');
    final identity = await _authService.resolveIdentity(email);

    // Cross-table collision — identifier exists in BOTH tables
    if (identity.hasConflict) {
      _errorMessage = 'Account data conflict. Please contact support.';
      debugPrint(
        '[LOGIN_COLLISION] identifier exists in both customers and employees',
      );
      _setLoading(false);
      return false;
    }

    // ── Phase B: authenticate exactly one resolved account ─────────────
    if (identity.customer != null) {
      // Customer-only path
      debugPrint('[LOGIN_CUSTOMER_LOOKUP]');
      final custResult = await _authService.login(
        input: email,
        password: password,
      );
      if (custResult.isSuccess && custResult.customer != null) {
        _currentUser = custResult.customer;
        _accountType = 'customer';
        _currentRole = 'customer';
        debugPrint(
          '[LOGIN_ACCOUNT_RESOLVED] type=customer id=${custResult.customer!.id} role=customer',
        );
        _setLoading(false);
        return true;
      }
      _errorMessage = custResult.errorMessage;
      _setLoading(false);
      return false;
    }

    if (identity.employee != null) {
      // Employee-only path
      debugPrint('[LOGIN_EMPLOYEE_LOOKUP]');
      final empResult = await _authService.loginEmployee(
        input: email,
        password: password,
      );
      if (empResult.isSuccess && empResult.employee != null) {
        _currentEmployee = empResult.employee;
        _accountType = 'employee';
        _currentRole = empResult.employee!.normalizedRole;
        debugPrint(
          '[LOGIN_ACCOUNT_RESOLVED] type=employee id=${empResult.employee!.id} role=$_currentRole',
        );
        debugPrint(
          '[LOGIN_SESSION_SAVED] accountType=$_accountType role=$_currentRole',
        );
        _setLoading(false);
        return true;
      }
      _errorMessage = empResult.errorMessage;
      _setLoading(false);
      return false;
    }

    // No identity found at all
    _errorMessage = 'Incorrect credentials.';
    _setLoading(false);
    return false;
  }

  // ── Staff Login (explicit, kept for admin usage) ───────────────────────

  Future<bool> staffLogin({
    required String input,
    required String password,
  }) async {
    _setLoading(true);
    _clearError();
    _currentUser = null;
    _currentEmployee = null;
    _accountType = '';
    _currentRole = '';
    final result = await _authService.loginEmployee(
      input: input,
      password: password,
    );
    if (result.isSuccess && result.employee != null) {
      _currentEmployee = result.employee;
      _accountType = 'employee';
      _currentRole = result.employee!.normalizedRole;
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
    _currentEmployee = null;
    _accountType = '';
    _currentRole = '';
    _setLoading(false);
  }

  void clearError() => _clearError();
  void _setLoading(bool v) {
    _isLoading = v;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
