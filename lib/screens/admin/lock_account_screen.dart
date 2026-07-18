import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../providers/admin_customer_provider.dart';
import '../../providers/auth_provider.dart';

class LockAccountScreen extends StatefulWidget {
  const LockAccountScreen({super.key});

  @override
  State<LockAccountScreen> createState() => _LockAccountScreenState();
}

class _LockAccountScreenState extends State<LockAccountScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final eid = context.read<AuthProvider>().currentEmployee?.id;
    if (eid != null) context.read<AdminCustomerProvider>().initForAdmin(eid);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Color _statusColor(String s) {
    switch (s) {
      case 'active':
        return Colors.green;
      case 'locked':
        return AppColors.destructive;
      case 'disabled':
        return Colors.grey;
      default:
        return AppColors.textMuted;
    }
  }

  void _showActionDialog(int customerId, String action, String label) {
    final reasonCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        title: Text(label),
        content: TextField(
          controller: reasonCtrl,
          decoration: const InputDecoration(
            hintText: 'Reason (required)',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final reason = reasonCtrl.text.trim();
              if (reason.isEmpty) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(
                    content: Text('Reason is required.'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
                return;
              }
              Navigator.pop(ctx);
              final p = context.read<AdminCustomerProvider>();
              bool ok;
              switch (action) {
                case 'lock':
                  ok = await p.lockCustomer(customerId, reason);
                  break;
                case 'unlock':
                  ok = await p.unlockCustomer(customerId, reason);
                  break;
                case 'disable':
                  ok = await p.disableCustomer(customerId, reason);
                  break;
                case 'enable':
                  ok = await p.enableCustomer(customerId, reason);
                  break;
                default:
                  ok = false;
              }
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(ok ? 'Success.' : (p.error ?? 'Failed.')),
                    behavior: SnackBarBehavior.floating,
                    backgroundColor: ok
                        ? AppColors.success
                        : AppColors.destructive,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AdminCustomerProvider>();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Customer Accounts', style: AppTextStyles.sectionTitle),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (v) => p.setKeyword(v),
                    decoration: InputDecoration(
                      hintText: 'Search...',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: AppColors.input,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                DropdownButton<String>(
                  value: p.filter,
                  items: const [
                    DropdownMenuItem(value: 'all', child: Text('All')),
                    DropdownMenuItem(value: 'active', child: Text('Active')),
                    DropdownMenuItem(value: 'locked', child: Text('Locked')),
                    DropdownMenuItem(
                      value: 'disabled',
                      child: Text('Disabled'),
                    ),
                  ],
                  onChanged: (v) => p.setFilter(v ?? 'all'),
                ),
              ],
            ),
          ),
          Expanded(
            child: p.isLoading
                ? const Center(child: CircularProgressIndicator())
                : p.customers.isEmpty
                ? Center(
                    child: Text(
                      'No customers.',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: () => p.load(),
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                      itemCount: p.customers.length,
                      itemBuilder: (_, i) {
                        final c = p.customers[i];
                        final status = c['status'] as String;
                        final sc = _statusColor(status);
                        return Card(
                          color: AppColors.card,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: AppColors.input,
                              child: Text(
                                (c['full_name'] as String? ?? '?')[0]
                                    .toUpperCase(),
                                style: TextStyle(color: AppColors.primary),
                              ),
                            ),
                            title: Text(
                              c['full_name'] as String? ?? '',
                              style: AppTextStyles.labelMedium.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              '${c['email']} · Failed: ${c['failed_login_attempts'] ?? 0}',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textMuted,
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: sc.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    status,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: sc,
                                    ),
                                  ),
                                ),
                                if (status != 'locked') ...[
                                  const SizedBox(width: 4),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.lock,
                                      color: AppColors.destructive,
                                      size: 20,
                                    ),
                                    onPressed: () => _showActionDialog(
                                      c['id'] as int,
                                      'lock',
                                      'Lock Account',
                                    ),
                                  ),
                                ],
                                if (status == 'locked') ...[
                                  const SizedBox(width: 4),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.lock_open,
                                      color: Colors.green,
                                      size: 20,
                                    ),
                                    onPressed: () => _showActionDialog(
                                      c['id'] as int,
                                      'unlock',
                                      'Unlock Account',
                                    ),
                                  ),
                                ],
                                if (status != 'disabled' &&
                                    status != 'locked') ...[
                                  const SizedBox(width: 4),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.block,
                                      color: Colors.grey,
                                      size: 20,
                                    ),
                                    onPressed: () => _showActionDialog(
                                      c['id'] as int,
                                      'disable',
                                      'Disable Account',
                                    ),
                                  ),
                                ],
                                if (status == 'disabled') ...[
                                  const SizedBox(width: 4),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.check_circle,
                                      color: Colors.green,
                                      size: 20,
                                    ),
                                    onPressed: () => _showActionDialog(
                                      c['id'] as int,
                                      'enable',
                                      'Enable Account',
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
