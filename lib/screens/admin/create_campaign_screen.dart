import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../data/models/campaign_model.dart';
import '../../providers/admin_campaign_provider.dart';
import '../../providers/auth_provider.dart';

class CreateCampaignScreen extends StatefulWidget {
  const CreateCampaignScreen({super.key});

  @override
  State<CreateCampaignScreen> createState() => _CreateCampaignScreenState();
}

class _CreateCampaignScreenState extends State<CreateCampaignScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController(),
      _titleCtrl = TextEditingController(),
      _msgCtrl = TextEditingController();
  String _channel = CampaignChannel.inApp,
      _audience = CampaignAudience.allCustomers;
  bool _scheduleMode = false;
  DateTime _scheduledAt = DateTime.now().add(const Duration(hours: 1));
  int? _editId;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final eid = context.read<AuthProvider>().currentEmployee?.id;
      final args = ModalRoute.of(context)?.settings.arguments;
      final editId = args is int ? args : null;
      context.read<AdminCampaignProvider>().initForAdmin(eid!);
      if (editId != null) {
        _editId = editId;
        // Load existing data from provider
        final p = context.read<AdminCampaignProvider>();
        final camp = p.campaigns.firstWhere(
          (c) => c['id'] == editId,
          orElse: () => <String, dynamic>{},
        );
        if (camp.isNotEmpty) {
          _nameCtrl.text = camp['name'] ?? '';
          _titleCtrl.text = camp['title'] ?? '';
          _msgCtrl.text = camp['message'] ?? '';
          _channel = camp['channel'] ?? CampaignChannel.inApp;
          _audience = camp['audience'] ?? CampaignAudience.allCustomers;
          if (camp['status'] == 'scheduled' && camp['scheduled_at'] != null) {
            _scheduleMode = true;
            _scheduledAt = DateTime.parse(camp['scheduled_at']);
          }
        }
      }
      setState(() => _loaded = true);
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _titleCtrl.dispose();
    _msgCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _scheduledAt,
      firstDate: DateTime.now().add(const Duration(minutes: 5)),
      lastDate: DateTime(2030),
    );
    if (d != null) {
      final t = TimeOfDay.fromDateTime(_scheduledAt);
      setState(
        () => _scheduledAt = DateTime(d.year, d.month, d.day, t.hour, t.minute),
      );
    }
  }

  Future<void> _save({bool sendNow = false}) async {
    if (!_formKey.currentState!.validate()) return;
    final p = context.read<AdminCampaignProvider>();
    bool ok;
    if (_editId != null) {
      ok = await p.update(
        id: _editId!,
        name: _nameCtrl.text,
        title: _titleCtrl.text,
        message: _msgCtrl.text,
        channel: _channel,
        audience: _audience,
      );
    } else {
      final id = await p.create(
        name: _nameCtrl.text,
        title: _titleCtrl.text,
        message: _msgCtrl.text,
        channel: _channel,
        audience: _audience,
        scheduledAt: _scheduleMode
            ? _scheduledAt.toUtc().toIso8601String()
            : null,
        sendNow: sendNow,
      );
      ok = id != null;
    }
    if (mounted) {
      if (ok) {
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(p.error ?? 'Failed.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded)
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    final p = context.watch<AdminCampaignProvider>();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          _editId != null ? 'Edit Campaign' : 'Create Campaign',
          style: AppTextStyles.sectionTitle,
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _f('Name', _nameCtrl),
              const SizedBox(height: 12),
              _f('Title', _titleCtrl),
              const SizedBox(height: 12),
              _f('Message', _msgCtrl, maxLines: 5),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _channel,
                decoration: const InputDecoration(
                  labelText: 'Channel',
                  border: OutlineInputBorder(),
                ),
                items: [
                  const DropdownMenuItem(
                    value: CampaignChannel.inApp,
                    child: Text('In-App Notification'),
                  ),
                  DropdownMenuItem(
                    value: CampaignChannel.email,
                    enabled: false,
                    child: const Text('Email (Not available)'),
                  ),
                  DropdownMenuItem(
                    value: CampaignChannel.sms,
                    enabled: false,
                    child: const Text('SMS (Not available)'),
                  ),
                ],
                onChanged: (v) =>
                    setState(() => _channel = v ?? CampaignChannel.inApp),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _audience,
                decoration: const InputDecoration(
                  labelText: 'Audience',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: CampaignAudience.allCustomers,
                    child: Text('All Customers'),
                  ),
                  DropdownMenuItem(
                    value: CampaignAudience.activeCustomers,
                    child: Text('Active Customers Only'),
                  ),
                ],
                onChanged: (v) => setState(
                  () => _audience = v ?? CampaignAudience.allCustomers,
                ),
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                title: const Text('Schedule for later'),
                value: _scheduleMode,
                onChanged: (v) => setState(() => _scheduleMode = v),
              ),
              if (_scheduleMode)
                ListTile(
                  title: const Text('Send at'),
                  subtitle: Text(_scheduledAt.toString().substring(0, 16)),
                  onTap: _pickDate,
                ),
              const SizedBox(height: 24),
              Row(
                children: [
                  if (p.isSaving)
                    const CircularProgressIndicator()
                  else ...[
                    if (_editId == null)
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _save(),
                          child: const Text('Save Draft'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.text,
                            side: const BorderSide(color: AppColors.muted),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                      ),
                  ],
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: p.isSaving
                          ? null
                          : () => _scheduleMode
                                ? p.schedule(_editId!, _scheduledAt).then((ok) {
                                    if (ok) Navigator.pop(context, true);
                                  })
                                : _save(sendNow: true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        minimumSize: const Size(0, 52),
                      ),
                      child: Text(
                        _scheduleMode ? 'Schedule' : 'Send Now',
                        style: AppTextStyles.button.copyWith(
                          color: AppColors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _f(String label, TextEditingController ctrl, {int maxLines = 1}) {
    return TextFormField(
      controller: ctrl,
      maxLines: maxLines,
      validator: (v) => v?.trim().isEmpty == true ? 'Required' : null,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    );
  }
}
