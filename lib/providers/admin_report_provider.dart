import 'package:flutter/material.dart';
import '../data/repositories/staff_report_repository.dart';

class AdminReportProvider extends ChangeNotifier {
  final StaffReportRepository _repo = StaffReportRepository();

  Map<String, dynamic>? _report;
  String _period = 'today';
  bool _isLoading = false;
  String? _error;

  Map<String, dynamic>? get report => _report;
  String get period => _period;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> load() async {
    _isLoading = true;
    notifyListeners();
    try {
      _report = await _repo.getRevenue(start: _start(), end: _end());
      _error = null;
    } catch (e) {
      _error = 'Failed.';
    }
    _isLoading = false;
    notifyListeners();
  }

  void setPeriod(String p) {
    _period = p;
    load();
  }

  DateTime _start() {
    final n = DateTime.now().toUtc();
    final today = DateTime.utc(n.year, n.month, n.day);
    switch (_period) {
      case 'today':
        return today;
      case 'week':
        return today.subtract(const Duration(days: 7));
      case 'month':
        return today.subtract(const Duration(days: 30));
      default:
        return today;
    }
  }

  DateTime _end() {
    final today = DateTime.utc(
      DateTime.now().toUtc().year,
      DateTime.now().toUtc().month,
      DateTime.now().toUtc().day,
    );
    return today.add(const Duration(days: 1));
  }

  void reset() {
    _report = null;
    _period = 'today';
    _isLoading = false;
    _error = null;
    notifyListeners();
  }
}
