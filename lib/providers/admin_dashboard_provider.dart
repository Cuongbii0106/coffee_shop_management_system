import 'package:flutter/material.dart';
import '../data/repositories/admin_customer_repository.dart';
import '../data/repositories/admin_employee_repository.dart';
import '../data/repositories/staff_report_repository.dart';

class AdminDashboardProvider extends ChangeNotifier {
  final AdminCustomerRepository _customerRepo = AdminCustomerRepository();
  final AdminEmployeeRepository _employeeRepo = AdminEmployeeRepository();
  final StaffReportRepository _staffReportRepo = StaffReportRepository();

  int _totalCustomers = 0, _activeCustomers = 0, _lockedCustomers = 0;
  int _activeStaff = 0, _lockedEmployees = 0;
  int _ordersToday = 0,
      _pendingOrders = 0,
      _completedToday = 0,
      _revenueToday = 0;
  bool _isLoading = false;
  String? _error;

  int get totalCustomers => _totalCustomers;
  int get activeCustomers => _activeCustomers;
  int get lockedCustomers => _lockedCustomers;
  int get activeStaff => _activeStaff;
  int get lockedEmployees => _lockedEmployees;
  int get ordersToday => _ordersToday;
  int get pendingOrders => _pendingOrders;
  int get completedToday => _completedToday;
  int get revenueToday => _revenueToday;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> load() async {
    _isLoading = true;
    notifyListeners();
    try {
      _totalCustomers = await _customerRepo.countByStatus('all');
      _activeCustomers = await _customerRepo.countByStatus('active');
      _lockedCustomers = await _customerRepo.countByStatus('locked');
      final staff = await _employeeRepo.getEmployees();
      _activeStaff = staff.where((e) => e['status'] == 'active').length;
      _lockedEmployees = staff.where((e) => e['status'] == 'locked').length;
      _completedToday = await _staffReportRepo.getTodayCompletedCount();
      _revenueToday = await _staffReportRepo.getTodayRevenue();
      _ordersToday = await _staffReportRepo.getTodayOrderCount();
      final kpi = await _staffReportRepo.getKpi();
      _pendingOrders = kpi['pending'] ?? 0;
      _error = null;
    } catch (e) {
      _error = 'Failed.';
    }
    _isLoading = false;
    notifyListeners();
  }

  void reset() {
    _totalCustomers = 0;
    _activeCustomers = 0;
    _lockedCustomers = 0;
    _activeStaff = 0;
    _lockedEmployees = 0;
    _ordersToday = 0;
    _pendingOrders = 0;
    _completedToday = 0;
    _revenueToday = 0;
    _isLoading = false;
    _error = null;
    notifyListeners();
  }
}
