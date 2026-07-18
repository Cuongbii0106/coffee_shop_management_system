import 'package:flutter/material.dart';
import '../data/models/notification_model.dart';
import '../data/repositories/notification_repository.dart';

class NotificationProvider extends ChangeNotifier {
  final NotificationRepository _repo = NotificationRepository();

  List<NotificationModel> _notifications = [];
  int _unreadCount = 0;
  bool _isLoading = false;
  String? _error;
  int? _customerId;

  List<NotificationModel> get notifications =>
      List.unmodifiable(_notifications);
  int get unreadCount => _unreadCount;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> initForCustomer(int? cid) async {
    _customerId = cid;
    if (cid == null) {
      reset();
      return;
    }
    await loadAll();
  }

  Future<void> loadAll() async {
    if (_customerId == null) return;
    _isLoading = true;
    notifyListeners();
    try {
      _notifications = await _repo.getForCustomer(_customerId!);
      _unreadCount = await _repo.getUnreadCount(_customerId!);
      _error = null;
    } catch (e) {
      _error = 'Failed to load notifications.';
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> refreshUnreadCount() async {
    if (_customerId == null) return;
    try {
      _unreadCount = await _repo.getUnreadCount(_customerId!);
      notifyListeners();
    } catch (_) {}
  }

  Future<void> markAsRead(int id) async {
    if (_customerId == null) return;
    await _repo.markAsRead(id, _customerId!);
    await refreshUnreadCount();
    await loadAll();
  }

  Future<void> markAllAsRead() async {
    if (_customerId == null) return;
    await _repo.markAllAsRead(_customerId!);
    await refreshUnreadCount();
    await loadAll();
  }

  void reset() {
    _notifications = [];
    _unreadCount = 0;
    _isLoading = false;
    _error = null;
    _customerId = null;
    notifyListeners();
  }
}
