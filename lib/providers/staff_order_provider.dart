import 'package:flutter/material.dart';
import '../data/models/order_item_detail_model.dart';
import '../data/repositories/staff_order_repository.dart';
import '../domain/services/staff_order_service.dart';

class StaffOrderProvider extends ChangeNotifier {
  final StaffOrderRepository _repo = StaffOrderRepository();
  final StaffOrderService _service = StaffOrderService();

  Map<String, int> _counts = {};
  int _todayCompleted = 0;
  int _todayRevenue = 0;
  List<Map<String, dynamic>> _recentOrders = [];
  List<Map<String, dynamic>> _orders = [];
  Map<String, dynamic>? _selectedOrder;
  List<OrderItemDetailModel> _selectedItems = [];
  List<dynamic> _selectedHistory = [];
  String _filter = 'all';
  String _keyword = '';
  bool _isLoading = false;
  bool _isUpdating = false;
  String? _error;
  int? _employeeId;

  Map<String, int> get counts => Map.unmodifiable(_counts);
  int get todayCompleted => _todayCompleted;
  int get todayRevenue => _todayRevenue;
  List<Map<String, dynamic>> get recentOrders =>
      List.unmodifiable(_recentOrders);
  List<Map<String, dynamic>> get orders => List.unmodifiable(_orders);
  Map<String, dynamic>? get selectedOrder => _selectedOrder;
  List<OrderItemDetailModel> get selectedItems =>
      List.unmodifiable(_selectedItems);
  List<dynamic> get selectedHistory => List.unmodifiable(_selectedHistory);
  String get filter => _filter;
  String get keyword => _keyword;
  bool get isLoading => _isLoading;
  bool get isUpdating => _isUpdating;
  String? get error => _error;

  Future<void> initForEmployee(int eid) async {
    _employeeId = eid;
    await loadDashboard();
  }

  Future<void> loadDashboard() async {
    _isLoading = true;
    notifyListeners();
    try {
      debugPrint('[STAFF_DASHBOARD_LOAD_START]');
      _counts = await _repo.getDashboardCounts();
      _todayCompleted = await _repo.getTodayCompletedCount();
      _todayRevenue = await _repo.getTodayRevenue();
      _recentOrders = await _repo.getRecentOrders();
      debugPrint(
        '[STAFF_DASHBOARD_LOAD_DONE] recent=${_recentOrders.length} counts=$_counts',
      );
      _error = null;
    } catch (e, stack) {
      debugPrint('[STAFF_ORDERS_ERROR] $e');
      debugPrint('[STAFF_ORDERS_STACK] $stack');
      _error = 'Failed to load dashboard.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadOrders({String? status, String? keyword}) async {
    _isLoading = true;
    notifyListeners();
    try {
      debugPrint('[STAFF_ORDERS_LOAD_START] filter=$status keyword=$keyword');
      _orders = await _repo.getAllOrders(
        status: status ?? _filter,
        keyword: keyword ?? _keyword,
      );
      _error = null;
      debugPrint('[STAFF_ORDERS_PROVIDER_DONE] count=${_orders.length}');
    } catch (error, stackTrace) {
      debugPrint('[STAFF_ORDERS_ERROR] $error');
      debugPrint('[STAFF_ORDERS_STACK] $stackTrace');
      _error = 'Failed to load orders.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setFilter(String f) {
    final normalized = f.trim().toLowerCase();
    _filter = normalized;
    loadOrders(status: normalized);
  }

  void setKeyword(String k) {
    _keyword = k;
    loadOrders(keyword: k);
  }

  Future<void> loadOrderDetail(int orderId) async {
    _isLoading = true;
    notifyListeners();
    try {
      _selectedOrder = await _repo.getOrderForStaff(orderId);
      _selectedItems = await _repo.getOrderItemsDetail(orderId);
      _selectedHistory = await _repo.getStatusHistory(orderId);
      _error = null;
    } catch (e) {
      _error = 'Failed to load order.';
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<bool> updateStatus(int orderId) async {
    if (_employeeId == null) return false;
    if (_isUpdating) {
      debugPrint('[STAFF_PROCESS] Already processing, ignoring double-tap');
      return false;
    }
    debugPrint('[STAFF_PROCESS_START] orderId=$orderId');
    _isUpdating = true;
    _error = null;
    notifyListeners();
    try {
      final ok = await _service.updateOrderStatus(
        orderId: orderId,
        employeeId: _employeeId!,
      );
      if (ok) {
        debugPrint('[STAFF_PROCESS_RELOAD_START]');
        await loadOrderDetail(orderId);
        await loadDashboard();
        await loadOrders();
        debugPrint('[STAFF_PROCESS_RELOAD_DONE]');
      }
      _isUpdating = false;
      notifyListeners();
      debugPrint('[STAFF_PROCESS_DONE] ok=$ok');
      return ok;
    } catch (e, stack) {
      debugPrint('[STAFF_PROCESS_ERROR] $e');
      debugPrint('[STAFF_PROCESS_STACK] $stack');
      _error = e.toString().replaceFirst('Exception: ', '');
      _isUpdating = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> refreshAll() async {
    await loadDashboard();
    await loadOrders();
  }

  void reset() {
    _counts = {};
    _todayCompleted = 0;
    _todayRevenue = 0;
    _recentOrders = [];
    _orders = [];
    _selectedOrder = null;
    _selectedItems = [];
    _selectedHistory = [];
    _filter = 'all';
    _keyword = '';
    _isLoading = false;
    _isUpdating = false;
    _error = null;
    _employeeId = null;
    notifyListeners();
  }
}
