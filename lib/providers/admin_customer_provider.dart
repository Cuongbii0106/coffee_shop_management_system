import 'package:flutter/material.dart';
import '../data/repositories/admin_customer_repository.dart';
import '../domain/services/admin_customer_service.dart';

class AdminCustomerProvider extends ChangeNotifier {
  final AdminCustomerRepository _repo = AdminCustomerRepository();
  final AdminCustomerService _service = AdminCustomerService();

  List<Map<String, dynamic>> _customers = [];
  String _filter = 'all';
  String _keyword = '';
  bool _isLoading = false;
  bool _isMutating = false;
  String? _error;
  int? _employeeId;

  List<Map<String, dynamic>> get customers => List.unmodifiable(_customers);
  String get filter => _filter;
  bool get isLoading => _isLoading;
  bool get isMutating => _isMutating;
  String? get error => _error;

  Future<void> initForAdmin(int eid) async {
    _employeeId = eid;
    await load();
  }

  Future<void> load() async {
    _isLoading = true;
    notifyListeners();
    try {
      _customers = await _repo.getCustomers(status: _filter, keyword: _keyword);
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

  void setKeyword(String k) {
    _keyword = k;
    load();
  }

  Future<bool> lockCustomer(int id, String? reason) async {
    if (_employeeId == null) return false;
    _isMutating = true;
    notifyListeners();
    try {
      await _service.lockCustomer(
        employeeId: _employeeId!,
        customerId: id,
        reason: reason,
      );
      await load();
      _isMutating = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      _isMutating = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> unlockCustomer(int id, String? reason) async {
    if (_employeeId == null) return false;
    _isMutating = true;
    notifyListeners();
    try {
      await _service.unlockCustomer(
        employeeId: _employeeId!,
        customerId: id,
        reason: reason,
      );
      await load();
      _isMutating = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      _isMutating = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> disableCustomer(int id, String? reason) async {
    if (_employeeId == null) return false;
    _isMutating = true;
    notifyListeners();
    try {
      await _service.disableCustomer(
        employeeId: _employeeId!,
        customerId: id,
        reason: reason,
      );
      await load();
      _isMutating = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      _isMutating = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> enableCustomer(int id, String? reason) async {
    if (_employeeId == null) return false;
    _isMutating = true;
    notifyListeners();
    try {
      await _service.enableCustomer(
        employeeId: _employeeId!,
        customerId: id,
        reason: reason,
      );
      await load();
      _isMutating = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      _isMutating = false;
      notifyListeners();
      return false;
    }
  }

  void reset() {
    _customers = [];
    _filter = 'all';
    _keyword = '';
    _isLoading = false;
    _isMutating = false;
    _error = null;
    _employeeId = null;
    notifyListeners();
  }
}
