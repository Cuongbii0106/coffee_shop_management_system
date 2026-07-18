import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../providers/admin_settings_provider.dart';
import '../../providers/auth_provider.dart';

class SystemSettingsScreen extends StatefulWidget {
  const SystemSettingsScreen({super.key});

  @override
  State<SystemSettingsScreen> createState() => _SystemSettingsScreenState();
}

class _SystemSettingsScreenState extends State<SystemSettingsScreen> {
  final _feeCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final eid = context.read<AuthProvider>().currentEmployee?.id;
    if (eid != null) context.read<AdminSettingsProvider>().initForAdmin(eid);
  }

  @override
  void dispose() {
    _feeCtrl.dispose();
    super.dispose();
  }

  void _updateFee() async {
    final v = _feeCtrl.text.trim();
    final n = int.tryParse(v);
    if (n == null || n < 0 || n > 1000000) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a valid fee (0-1,000,000).'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final p = context.read<AdminSettingsProvider>();
    final ok = await p.updateSetting('delivery_fee', v);
    if (mounted)
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ok ? 'Updated.' : (p.error ?? 'Failed.')),
          behavior: SnackBarBehavior.floating,
          backgroundColor: ok ? AppColors.success : AppColors.destructive,
        ),
      );
  }

  void _toggle(String key, bool current) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        title: Text(
          key == 'store_open'
              ? (current ? 'Close Store?' : 'Open Store?')
              : (current ? 'Enable Maintenance?' : 'Disable Maintenance?'),
        ),
        content: Text(
          key == 'maintenance_mode' && !current
              ? 'Customers will be able to place orders again.'
              : 'Are you sure?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    final p = context.read<AdminSettingsProvider>();
    final ok = await p.updateSetting(key, current ? 'false' : 'true');
    if (mounted)
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ok ? 'Updated.' : (p.error ?? 'Failed.')),
          behavior: SnackBarBehavior.floating,
          backgroundColor: ok ? AppColors.success : AppColors.destructive,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AdminSettingsProvider>();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('System Settings', style: AppTextStyles.sectionTitle),
      ),
      body: p.isLoading
          ? const Center(child: CircularProgressIndicator())
          : p.error != null
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    p.error!,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.destructive,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => p.load(),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: () => p.load(),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Delivery Fee',
                          style: AppTextStyles.labelLarge.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Flat delivery fee applied to all orders.',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _feeCtrl,
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  labelText: 'Fee (VND)',
                                  border: const OutlineInputBorder(),
                                  suffixText: 'VND',
                                ),
                                onChanged: (_) {},
                              ),
                            ),
                            const SizedBox(width: 12),
                            ElevatedButton(
                              onPressed: _updateFee,
                              child: const Text('Save'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  _switch(
                    'Store Open',
                    'store_open',
                    p.settings
                            .firstWhere(
                              (s) => s.key == 'store_open',
                              orElse: () => p.settings.first,
                            )
                            .boolValue ??
                        true,
                    _toggle,
                  ),
                  const SizedBox(height: 20),
                  _switch(
                    'Maintenance Mode',
                    'maintenance_mode',
                    p.settings
                            .firstWhere(
                              (s) => s.key == 'maintenance_mode',
                              orElse: () => p.settings.first,
                            )
                            .boolValue ??
                        false,
                    _toggle,
                  ),
                ],
              ),
            ),
    );
  }

  Widget _switch(
    String title,
    String key,
    bool value,
    void Function(String, bool) onToggle,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.labelLarge.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  value ? 'Enabled' : 'Disabled',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: value ? Colors.green : AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Switch(value: value, onChanged: (v) => onToggle(key, value)),
        ],
      ),
    );
  }
}
