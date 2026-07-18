import 'dart:async';
import 'package:flutter/material.dart';
import '../data/repositories/staff_feedback_repository.dart';

class StaffFeedbackProvider extends ChangeNotifier {
  final StaffFeedbackRepository _repo = StaffFeedbackRepository();
  List<Map<String, dynamic>> _feedbacks = [];
  Map<String, dynamic> _summary = {};
  int? _filterRating;
  String _keyword = '';
  bool _isLoading = false;
  String? _error;
  Timer? _debounce;

  List<Map<String, dynamic>> get feedbacks => List.unmodifiable(_feedbacks);
  Map<String, dynamic> get summary => Map.unmodifiable(_summary);
  int? get filterRating => _filterRating;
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
      _feedbacks = await _repo.getAll(rating: _filterRating, keyword: _keyword);
      _summary = await _repo.getRatingSummary();
      _error = null;
    } catch (e) {
      _error = 'Failed.';
    }
    _isLoading = false;
    notifyListeners();
  }

  void setFilter(int? rating) {
    _filterRating = rating;
    load();
  }

  void search(String k) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () => _setKeyword(k));
  }

  void _setKeyword(String k) {
    _keyword = k;
    load();
  }

  void reset() {
    _feedbacks = [];
    _summary = {};
    _filterRating = null;
    _keyword = '';
    _isLoading = false;
    _error = null;
    _debounce?.cancel();
    notifyListeners();
  }
}
