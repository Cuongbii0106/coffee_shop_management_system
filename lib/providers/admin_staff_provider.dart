import 'package:flutter/material.dart';
import '../data/repositories/admin_employee_repository.dart';
import '../domain/services/admin_employee_service.dart';

class AdminStaffProvider extends ChangeNotifier {
  final AdminEmployeeRepository _repo = AdminEmployeeRepository();
  final AdminEmployeeService _service = AdminEmployeeService();

  List<Map<String, dynamic>> _employees = [];
  String _filter = 'all';
  int? _filterRoleId;
  String _keyword = '';
  bool _isLoading = false;
  bool _isSaving = false;
  String? _error;
  int? _adminId;

  List<Map<String, dynamic>> get employees => List.unmodifiable(_employees);
  String get filter => _filter;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get error => _error;

  Future<void> initForAdmin(int aid) async {
    _adminId = aid;
    await load();
  }

  Future<void> load() async {
    _isLoading = true;
    notifyListeners();
    try {
      _employees = await _repo.getEmployees(
        keyword: _keyword,
        roleId: _filterRoleId,
        status: _filter,
      );
      _error = null;
    } catch (e) {
      _error = 'Failed.';
    }
    _isLoading = false;
    notifyListeners();
  }

  void setFilter(String f) {
    _filter = f;
    load();
  }

  void setRoleFilter(int? rid) {
    _filterRoleId = rid;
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
    required int roleId,
    required String password,
  }) async {
    if (_adminId == null) return null;
    _isSaving = true;
    _error = null;
    notifyListeners();
    try {
      final id = await _service.createEmployee(
        adminId: _adminId!,
        fullName: name,
        code: code,
        email: email,
        phone: phone,
        roleId: roleId,
        password: password,
      );
      await load();
      _isSaving = false;
      notifyListeners();
      return id;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      _isSaving = false;
      notifyListeners();
      return null;
    }
  }

  Future<bool> update({
    required int id,
    required String name,
    required String email,
    required String phone,
    required int roleId,
  }) async {
    if (_adminId == null) return false;
    _isSaving = true;
    _error = null;
    notifyListeners();
    try {
      await _service.updateEmployee(
        adminId: _adminId!,
        targetId: id,
        fullName: name,
        email: email,
        phone: phone,
        roleId: roleId,
      );
      await load();
      _isSaving = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      _isSaving = false;
      notifyListeners();
      return false;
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
    _error = null;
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
      _isSaving = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      _isSaving = false;
      notifyListeners();
      return false;
    }
  }

  void reset() {
    _employees = [];
    _filter = 'all';
    _filterRoleId = null;
    _keyword = '';
    _isLoading = false;
    _isSaving = false;
    _error = null;
    _adminId = null;
    notifyListeners();
  }
}
