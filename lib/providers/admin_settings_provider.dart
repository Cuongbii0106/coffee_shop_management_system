import 'package:flutter/material.dart';
import '../data/models/system_setting_model.dart';
import '../data/repositories/system_settings_repository.dart';
import '../domain/services/system_settings_service.dart';

class AdminSettingsProvider extends ChangeNotifier {
  final SystemSettingsRepository _repo = SystemSettingsRepository();
  final SystemSettingsService _service = SystemSettingsService();

  List<SystemSettingModel> _settings = [];
  bool _isLoading = false;
  bool _isSaving = false;
  String? _error;
  int? _employeeId;

  List<SystemSettingModel> get settings => List.unmodifiable(_settings);
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get error => _error;

  Future<void> initForAdmin(int eid) async {
    _employeeId = eid;
    await load();
  }

  Future<void> load() async {
    _isLoading = true;
    notifyListeners();
    try {
      _settings = await _repo.getAll();
      _error = null;
    } catch (e) {
      _error = 'Failed.';
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<bool> updateSetting(String key, String value) async {
    if (_employeeId == null) return false;
    _isSaving = true;
    _error = null;
    notifyListeners();
    try {
      await _service.updateSetting(
        employeeId: _employeeId!,
        key: key,
        value: value,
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

  void reset() {
    _settings = [];
    _isLoading = false;
    _isSaving = false;
    _error = null;
    _employeeId = null;
    notifyListeners();
  }
}
