import 'package:flutter/material.dart';
import '../data/repositories/staff_report_repository.dart';

class StaffReportProvider extends ChangeNotifier {
  final StaffReportRepository _repo = StaffReportRepository();
  Map<String, dynamic>? _report;
  Map<String, int> _kpi = {};
  String _period = 'today';
  DateTime? _customStart;
  DateTime? _customEnd;
  bool _isLoading = false;
  String? _error;

  Map<String, dynamic>? get report => _report;
  Map<String, int> get kpi => Map.unmodifiable(_kpi);
  String get period => _period;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> load() async {
    _isLoading = true;
    notifyListeners();
    try {
      _kpi = await _repo.getKpi();
      DateTime start, end;
      switch (_period) {
        case 'today':
          start = _today();
          end = start.add(const Duration(days: 1));
          break;
        case 'week':
          start = _today().subtract(const Duration(days: 7));
          end = _today().add(const Duration(days: 1));
          break;
        case 'month':
          start = _today().subtract(const Duration(days: 30));
          end = _today().add(const Duration(days: 1));
          break;
        case 'custom':
          start = _customStart ?? _today();
          end = _customEnd ?? _today().add(const Duration(days: 1));
          break;
        default:
          start = _today();
          end = _today().add(const Duration(days: 1));
      }
      _report = await _repo.getRevenue(start: start, end: end);
      _error = null;
    } catch (e) {
      _error = 'Failed to load.';
    }
    _isLoading = false;
    notifyListeners();
  }

  void setPeriod(String p, {DateTime? start, DateTime? end}) {
    _period = p;
    _customStart = start;
    _customEnd = end;
    load();
  }

  void reset() {
    _report = null;
    _kpi = {};
    _period = 'today';
    _error = null;
    _isLoading = false;
    notifyListeners();
  }

  DateTime _today() {
    final n = DateTime.now().toUtc();
    return DateTime.utc(n.year, n.month, n.day);
  }
}
