import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../providers/admin_audit_provider.dart';

class AuditLogsScreen extends StatefulWidget {
  const AuditLogsScreen({super.key});

  @override
  State<AuditLogsScreen> createState() => _AuditLogsScreenState();
}

class _AuditLogsScreenState extends State<AuditLogsScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    context.read<AdminAuditProvider>().load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Color _color(String? a) {
    if (a == null) return AppColors.textMuted;
    if (a.contains('locked') ||
        a.contains('disabled') ||
        a.contains('cancelled'))
      return AppColors.destructive;
    if (a.contains('created')) return Colors.green;
    if (a.contains('updated') || a.contains('changed')) return Colors.blue;
    if (a.contains('sent')) return Colors.orange;
    return AppColors.textMuted;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AdminAuditProvider>();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Audit Logs', style: AppTextStyles.sectionTitle),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => p.search(v),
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
          Expanded(
            child: p.isLoading
                ? const Center(child: CircularProgressIndicator())
                : p.logs.isEmpty
                ? Center(
                    child: Text(
                      'No audit logs.',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: () => p.load(),
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                      itemCount: p.logs.length,
                      itemBuilder: (_, i) {
                        final l = p.logs[i];
                        return Card(
                          color: AppColors.card,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: ListTile(
                            leading: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: _color(
                                  l['action'] as String?,
                                ).withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.history,
                                color: _color(l['action'] as String?),
                                size: 20,
                              ),
                            ),
                            title: Text(
                              '${l['action']}',
                              style: AppTextStyles.labelSmall.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              '${l['actor_name'] ?? 'System'} · ${l['entity_type']}#${l['entity_id'] ?? '-'} · ${(l['created_at'] as String).substring(0, 16)}',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textMuted,
                              ),
                            ),
                            onTap: () => _detail(l),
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

  void _detail(Map<String, dynamic> l) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        title: Text('${l['action']}', style: AppTextStyles.labelLarge),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _r('Action', '${l['action']}'),
              _r('Entity', '${l['entity_type']} #${l['entity_id'] ?? '-'}'),
              _r(
                'Actor',
                '${l['actor_name'] ?? 'System'} (${l['actor_code'] ?? 'N/A'})',
              ),
              if (l['details'] != null) _r('Details', '${l['details']}'),
              _r('Time', '${l['created_at']}'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _r(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.labelSmall.copyWith(color: AppColors.textMuted),
        ),
        Text(value, style: AppTextStyles.bodyMedium),
      ],
    ),
  );
}
