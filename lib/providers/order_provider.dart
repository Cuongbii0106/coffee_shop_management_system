import 'package:flutter/material.dart';
import '../data/models/order_detail_model.dart';
import '../data/models/order_model.dart';
import '../data/repositories/order_repository.dart';
import '../domain/services/order_service.dart';

class OrderProvider extends ChangeNotifier {
  final OrderRepository _orderRepo = OrderRepository();
  final OrderService _orderService = OrderService();

  List<OrderModel> _orders = [];
  OrderDetailModel? _selectedOrder;
  String _selectedFilter = 'all';
  bool _isLoadingHistory = false;
  bool _isLoadingDetail = false;
  bool _isCancelling = false;
  String? _errorMessage;
  int? _customerId;

  List<OrderModel> get orders => List.unmodifiable(_orders);
  OrderDetailModel? get selectedOrder => _selectedOrder;
  String get selectedFilter => _selectedFilter;
  bool get isLoadingHistory => _isLoadingHistory;
  bool get isLoadingDetail => _isLoadingDetail;
  bool get isCancelling => _isCancelling;
  String? get errorMessage => _errorMessage;
  int? get customerId => _customerId;

  // ── Init ───────────────────────────────────────────────────────────────

  Future<void> initializeForCustomer(int? cid) async {
    _customerId = cid;
    if (cid == null) {
      resetForLogout();
      return;
    }
    await loadOrderHistory();
  }

  Future<void> loadOrderHistory({String? status}) async {
    if (_customerId == null) return;
    _isLoadingHistory = true;
    _errorMessage = null;
    notifyListeners();

    // Resolve the actual status filter to pass to repository:
    // - Explicit null → use _selectedFilter (but 'all' means no filter)
    // - Non-null → use as-is
    final effectiveStatus = status ?? _selectedFilter;
    final repoStatus = (effectiveStatus == 'all') ? null : effectiveStatus;

    debugPrint(
      '[ORDER_HISTORY_LOAD] customerId=$_customerId filter=$effectiveStatus repoStatus=$repoStatus',
    );

    try {
      _orders = await _orderRepo.getOrdersByCustomer(
        _customerId!,
        status: repoStatus,
      );
      debugPrint('[ORDER_HISTORY_LOAD_DONE] count=${_orders.length}');
    } catch (error, stackTrace) {
      debugPrint('[ORDER_HISTORY_ERROR] $error');
      debugPrint('[ORDER_HISTORY_STACK] $stackTrace');
      _errorMessage = 'Failed to load orders.';
      _orders = [];
    } finally {
      _isLoadingHistory = false;
      notifyListeners();
    }
  }

  void setFilter(String filter) {
    final normalized = filter.trim().toLowerCase();
    debugPrint('[ORDER_HISTORY_FILTER] $normalized');
    _selectedFilter = normalized;
    loadOrderHistory(status: normalized == 'all' ? null : normalized);
  }

  // ── Detail ─────────────────────────────────────────────────────────────

  Future<void> loadOrderDetail(int orderId) async {
    if (_customerId == null) return;
    _isLoadingDetail = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _selectedOrder = await _orderRepo.getOrderDetail(orderId, _customerId!);
    } catch (e) {
      _errorMessage = 'Failed to load order details.';
    } finally {
      _isLoadingDetail = false;
      notifyListeners();
    }
  }

  Future<void> refreshSelectedOrder() async {
    if (_selectedOrder == null) return;
    await loadOrderDetail(_selectedOrder!.order.id!);
  }

  // ── Cancel ─────────────────────────────────────────────────────────────

  Future<bool> cancelOrder(int orderId, String? reason) async {
    if (_customerId == null) return false;
    _isCancelling = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final success = await _orderService.cancelOrder(
        orderId: orderId,
        customerId: _customerId!,
        reason: reason,
      );
      if (success) {
        await refreshSelectedOrder();
        await loadOrderHistory();
      } else {
        _errorMessage = 'This order can no longer be cancelled.';
      }
      _isCancelling = false;
      notifyListeners();
      return success;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      _isCancelling = false;
      notifyListeners();
      return false;
    }
  }

  // ── Reset ──────────────────────────────────────────────────────────────

  void resetForLogout() {
    _orders = [];
    _selectedOrder = null;
    _selectedFilter = 'all';
    _isLoadingHistory = false;
    _isLoadingDetail = false;
    _isCancelling = false;
    _errorMessage = null;
    _customerId = null;
    notifyListeners();
  }
}
