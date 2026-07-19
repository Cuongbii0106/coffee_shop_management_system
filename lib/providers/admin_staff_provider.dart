import 'package:flutter/foundation.dart';
import '../core/errors/business_exception.dart';
import '../data/repositories/admin_employee_repository.dart';
import '../domain/services/admin_employee_service.dart';

class AdminStaffProvider extends ChangeNotifier {
  final AdminEmployeeRepository _repo = AdminEmployeeRepository();
  final AdminEmployeeService _service = AdminEmployeeService();

  List<Map<String, dynamic>> _employees = [];
  List<Map<String, dynamic>> _availableRoles = [];
  String _filter = 'all';
  String _keyword = '';
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;
  String? _errorField;
  int? _adminId;

  List<Map<String, dynamic>> get employees => List.unmodifiable(_employees);

  /// Non-admin roles loaded dynamically from the roles table.
  List<Map<String, dynamic>> get availableRoles =>
      List.unmodifiable(_availableRoles);

  String get filter => _filter;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;

  /// User-facing error message for display in form.
  String? get errorMessage => _errorMessage;

  /// Field associated with the current error.
  String? get errorField => _errorField;

  /// Backward-compat alias for [errorMessage].
  String? get error => _errorMessage;

  /// Clear the create form error for a specific field.
  void clearCreateError({String? field}) {
    if (field == null || _errorField == field) {
      _errorMessage = null;
      _errorField = null;
      notifyListeners();
    }
  }

  Future<void> initForAdmin(int aid) async {
    _adminId = aid;
    await Future.wait([load(), _loadRoles()]);
  }

  Future<void> _loadRoles() async {
    try {
      _availableRoles = await _repo.getAssignableStaffRoles();
    } catch (_) {
      _availableRoles = [];
    }
    notifyListeners();
  }

  Future<void> load() async {
    _isLoading = true;
    notifyListeners();
    try {
      final isRoleFilter = _filter == 'staff';
      _employees = await _repo.getEmployees(
        keyword: _keyword,
        roleName: isRoleFilter ? _filter : null,
        status: isRoleFilter ? null : _filter,
      );
      _errorMessage = null;
    } catch (e) {
      _errorMessage = 'Failed.';
    }
    _isLoading = false;
    notifyListeners();
  }

  void setFilter(String f) {
    _filter = f;
    load();
  }

  void setKeyword(String k) {
    _keyword = k;
    load();
  }

  Future<int?> create({
    required String name,
    required String code,
    required String email,
    required String phone,
    required String roleName,
    required String password,
  }) async {
    if (_adminId == null) return null;
    _isSaving = true;
    _errorMessage = null;
    _errorField = null;
    notifyListeners();
    try {
      final id = await _service.createEmployee(
        adminId: _adminId!,
        fullName: name,
        code: code,
        email: email,
        phone: phone,
        roleName: roleName,
        password: password,
      );
      await load();
      debugPrint('[STAFF_CREATE_PROVIDER_RELOAD_DONE]');
      debugPrint('[STAFF_CREATE_DIALOG_SHOWN]');
      return id;
    } on BusinessException catch (e, stack) {
      _errorMessage = e.message;
      _errorField = e.field ?? 'general';
      debugPrint(
        '[STAFF_CREATE_BUSINESS_ERROR] field=${e.field} message=${e.message}',
      );
      debugPrint('[STAFF_CREATE_STACK] $stack');
      return null;
    } catch (e, stack) {
      _errorMessage = 'Unable to create the staff account. Please try again.';
      _errorField = 'general';
      debugPrint('[STAFF_CREATE_UNEXPECTED_ERROR] $e');
      debugPrint('[STAFF_CREATE_STACK] $stack');
      return null;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> update({
    required int id,
    required String name,
    required String email,
    required String phone,
    required String roleName,
  }) async {
    if (_adminId == null) return false;
    _isSaving = true;
    _errorMessage = null;
    _errorField = null;
    notifyListeners();
    try {
      await _service.updateEmployee(
        adminId: _adminId!,
        targetId: id,
        fullName: name,
        email: email,
        phone: phone,
        roleName: roleName,
      );
      await load();
      return true;
    } on BusinessException catch (e) {
      _errorMessage = e.message;
      _errorField = e.field ?? 'general';
      return false;
    } catch (e) {
      _errorMessage = 'Unable to update the staff account. Please try again.';
      _errorField = 'general';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> lockEmployee(int id, String? reason) async {
    return _doStatus(id, 'lock', reason);
  }

  Future<bool> unlockEmployee(int id, String? reason) async {
    return _doStatus(id, 'unlock', reason);
  }

  Future<bool> disableEmployee(int id, String? reason) async {
    return _doStatus(id, 'disable', reason);
  }

  Future<bool> enableEmployee(int id, String? reason) async {
    return _doStatus(id, 'enable', reason);
  }

  Future<bool> _doStatus(int id, String action, String? reason) async {
    if (_adminId == null) return false;
    _isSaving = true;
    _errorMessage = null;
    _errorField = null;
    notifyListeners();
    try {
      switch (action) {
        case 'lock':
          await _service.lockEmployee(
            adminId: _adminId!,
            targetId: id,
            reason: reason,
          );
          break;
        case 'unlock':
          await _service.unlockEmployee(
            adminId: _adminId!,
            targetId: id,
            reason: reason,
          );
          break;
        case 'disable':
          await _service.disableEmployee(
            adminId: _adminId!,
            targetId: id,
            reason: reason,
          );
          break;
        case 'enable':
          await _service.enableEmployee(
            adminId: _adminId!,
            targetId: id,
            reason: reason,
          );
          break;
      }
      await load();
      return true;
    } on BusinessException catch (e) {
      _errorMessage = e.message;
      _errorField = e.field ?? 'general';
      return false;
    } catch (e) {
      _errorMessage = 'Unable to complete the action. Please try again.';
      _errorField = 'general';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  void reset() {
    _employees = [];
    _availableRoles = [];
    _filter = 'all';
    _keyword = '';
    _isLoading = false;
    _isSaving = false;
    _errorMessage = null;
    _errorField = null;
    _adminId = null;
    notifyListeners();
  }
}
