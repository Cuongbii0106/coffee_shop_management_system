import 'dart:async';
import 'package:flutter/material.dart';
import '../data/repositories/audit_log_repository.dart';

class AdminAuditProvider extends ChangeNotifier {
  final AuditLogRepository _repo = AuditLogRepository();

  List<Map<String, dynamic>> _logs = [];
  String? _action;
  String _keyword = '';
  bool _isLoading = false;
  String? _error;
  Timer? _debounce;

  List<Map<String, dynamic>> get logs => List.unmodifiable(_logs);
  String? get filterAction => _action;
  bool get isLoading => _isLoading;
  String? get error => _error;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> load() async {
    _isLoading = true;
    notifyListeners();
    try {
      _logs = await _repo.list(action: _action, keyword: _keyword, limit: 200);
      _error = null;
    } catch (e) {
      _error = 'Failed.';
    }
    _isLoading = false;
    notifyListeners();
  }

  void setAction(String? a) {
    _action = a;
    load();
  }

  void search(String k) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      _keyword = k;
      load();
    });
  }

  void reset() {
    _logs = [];
    _action = null;
    _keyword = '';
    _isLoading = false;
    _error = null;
    _debounce?.cancel();
    notifyListeners();
  }
}
