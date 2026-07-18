import 'package:flutter/material.dart';
import '../data/repositories/campaign_repository.dart';
import '../domain/services/campaign_service.dart';

class AdminCampaignProvider extends ChangeNotifier {
  final CampaignRepository _repo = CampaignRepository();
  final CampaignService _service = CampaignService();

  List<Map<String, dynamic>> _campaigns = [];
  String _filter = 'all';
  String _keyword = '';
  bool _isLoading = false;
  bool _isSaving = false;
  String? _error;
  int? _adminId;

  List<Map<String, dynamic>> get campaigns => List.unmodifiable(_campaigns);
  String get filter => _filter;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get error => _error;

  Future<void> initForAdmin(int aid) async {
    _adminId = aid;
    await _service.processDueCampaigns();
    await load();
  }

  Future<void> load() async {
    _isLoading = true;
    notifyListeners();
    try {
      _campaigns = await _repo.getCampaigns(status: _filter, keyword: _keyword);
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

  Future<int?> create({
    required String name,
    required String title,
    required String message,
    required String channel,
    required String audience,
    String? scheduledAt,
    bool sendNow = false,
  }) async {
    if (_adminId == null) return null;
    _isSaving = true;
    _error = null;
    notifyListeners();
    try {
      final id = await _service.createCampaign(
        adminId: _adminId!,
        name: name,
        title: title,
        message: message,
        channel: channel,
        audience: audience,
        scheduledAt: scheduledAt,
        sendNow: sendNow,
      );
      await load();
      _isSaving = false;
      notifyListeners();
      return id;
    } catch (e) {
      _error = e.toString().replaceFirst('Exception: ', '');
      _isSaving = false;
      notifyListeners();
      return null;
    }
  }

  Future<bool> update({
    required int id,
    required String name,
    required String title,
    required String message,
    required String channel,
    required String audience,
  }) async {
    if (_adminId == null) return false;
    _isSaving = true;
    _error = null;
    notifyListeners();
    try {
      await _service.updateCampaign(
        adminId: _adminId!,
        campaignId: id,
        name: name,
        title: title,
        message: message,
        channel: channel,
        audience: audience,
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

  Future<bool> send(int id) async {
    if (_adminId == null) return false;
    _isSaving = true;
    _error = null;
    notifyListeners();
    try {
      await _service.sendCampaign(adminId: _adminId!, campaignId: id);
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

  Future<bool> cancel(int id) async {
    if (_adminId == null) return false;
    _isSaving = true;
    _error = null;
    notifyListeners();
    try {
      await _service.cancelCampaign(adminId: _adminId!, campaignId: id);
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

  Future<bool> schedule(int id, DateTime at) async {
    if (_adminId == null) return false;
    _isSaving = true;
    _error = null;
    notifyListeners();
    try {
      await _service.scheduleCampaign(
        adminId: _adminId!,
        campaignId: id,
        at: at,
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
    _campaigns = [];
    _filter = 'all';
    _keyword = '';
    _isLoading = false;
    _isSaving = false;
    _error = null;
    _adminId = null;
    notifyListeners();
  }
}
