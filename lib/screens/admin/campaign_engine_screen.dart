import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../providers/admin_campaign_provider.dart';
import '../../providers/auth_provider.dart';

class CampaignEngineScreen extends StatefulWidget {
  const CampaignEngineScreen({super.key});

  @override
  State<CampaignEngineScreen> createState() => _CampaignEngineScreenState();
}

class _CampaignEngineScreenState extends State<CampaignEngineScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final eid = context.read<AuthProvider>().currentEmployee?.id;
    if (eid != null) context.read<AdminCampaignProvider>().initForAdmin(eid);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Color _sc(String s) {
    switch (s) {
      case 'draft':
        return Colors.grey;
      case 'scheduled':
        return Colors.blue;
      case 'sent':
        return Colors.green;
      case 'cancelled':
        return AppColors.destructive;
      default:
        return AppColors.textMuted;
    }
  }

  void _confirm(int id, String action) async {
    final p = context.read<AdminCampaignProvider>();
    bool ok = false;
    if (action == 'send') {
      ok = await p.send(id);
    } else if (action == 'cancel') {
      ok = await p.cancel(id);
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ok ? 'Success.' : (p.error ?? 'Failed.')),
          behavior: SnackBarBehavior.floating,
          backgroundColor: ok ? AppColors.success : AppColors.destructive,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AdminCampaignProvider>();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Campaign Engine', style: AppTextStyles.sectionTitle),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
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
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: ['all', 'draft', 'scheduled', 'sent', 'cancelled']
                  .map(
                    (f) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Text(f[0].toUpperCase() + f.substring(1)),
                        selected: p.filter == f,
                        onSelected: (_) => p.setFilter(f),
                        selectedColor: AppColors.primary,
                        labelStyle: TextStyle(
                          color: p.filter == f
                              ? AppColors.white
                              : AppColors.text,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          Expanded(
            child: p.isLoading
                ? const Center(child: CircularProgressIndicator())
                : p.campaigns.isEmpty
                ? Center(
                    child: Text(
                      'No campaigns.',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: () => p.load(),
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                      itemCount: p.campaigns.length,
                      itemBuilder: (_, i) {
                        final c = p.campaigns[i];
                        final st = c['status'] as String;
                        final sc = _sc(st);
                        return Card(
                          color: AppColors.card,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: ListTile(
                            title: Text(
                              c['name'] as String,
                              style: AppTextStyles.labelMedium.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              '${c['channel']} · ${c['audience']} · Sent: ${c['delivered_count'] ?? 0}/${c['total_count'] ?? 0}',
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
                                    st,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: sc,
                                    ),
                                  ),
                                ),
                                if (st == 'draft' || st == 'scheduled') ...[
                                  IconButton(
                                    icon: const Icon(
                                      Icons.send,
                                      size: 18,
                                      color: AppColors.primary,
                                    ),
                                    onPressed: () =>
                                        _confirm(c['id'] as int, 'send'),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.cancel,
                                      size: 18,
                                      color: AppColors.destructive,
                                    ),
                                    onPressed: () =>
                                        _confirm(c['id'] as int, 'cancel'),
                                  ),
                                ],
                                if (st == 'draft' || st == 'scheduled')
                                  IconButton(
                                    icon: const Icon(Icons.edit, size: 18),
                                    onPressed: () => Navigator.pushNamed(
                                      context,
                                      '/admin/campaign/edit',
                                      arguments: c['id'],
                                    ),
                                  ),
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
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.pushNamed(context, '/admin/campaign/create'),
        backgroundColor: AppColors.primary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
