import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../providers/staff_report_provider.dart';

class StaffReportsScreen extends StatefulWidget {
  const StaffReportsScreen({super.key});

  @override
  State<StaffReportsScreen> createState() => _StaffReportsScreenState();
}

class _StaffReportsScreenState extends State<StaffReportsScreen> {
  @override
  void initState() {
    super.initState();
    context.read<StaffReportProvider>().load();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<StaffReportProvider>();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Revenue Report', style: AppTextStyles.sectionTitle),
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
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _chip(
                          'Today',
                          p.period == 'today',
                          () => p.setPeriod('today'),
                        ),
                        _chip(
                          'Week',
                          p.period == 'week',
                          () => p.setPeriod('week'),
                        ),
                        _chip(
                          'Month',
                          p.period == 'month',
                          () => p.setPeriod('month'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    if (p.report != null) ...[
                      Row(
                        children: [
                          _card(
                            'Revenue',
                            '${(p.report!['totalRevenue'] as int) ~/ 1000}k',
                            Icons.monetization_on,
                            Colors.green,
                          ),
                          const SizedBox(width: 12),
                          _card(
                            'Orders',
                            '${p.report!['completedCount']}',
                            Icons.receipt,
                            AppColors.primary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _card(
                            'Avg Order',
                            '${p.report!['avgOrder'] ~/ 1000}k',
                            Icons.trending_up,
                            Colors.orange,
                          ),
                          const SizedBox(width: 12),
                          _card(
                            'Pending',
                            '${p.kpi['pending'] ?? 0}',
                            Icons.pending,
                            Colors.blue,
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      if ((p.report!['daily'] as List).isNotEmpty)
                        Text('Daily Revenue', style: AppTextStyles.labelLarge),
                      const SizedBox(height: 8),
                      ...(p.report!['daily'] as List).map(
                        (d) => ListTile(
                          title: Text(
                            '${d['day']}',
                            style: AppTextStyles.labelMedium,
                          ),
                          trailing: Text(
                            '${(d['rev'] as int) ~/ 1000}k · ${d['cnt']} orders',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      if ((p.report!['topProducts'] as List).isNotEmpty) ...[
                        Text('Top Products', style: AppTextStyles.labelLarge),
                        const SizedBox(height: 8),
                        ...(p.report!['topProducts'] as List)
                            .take(5)
                            .map(
                              (t) => ListTile(
                                title: Text(
                                  '${t['name']}',
                                  style: AppTextStyles.labelMedium,
                                ),
                                trailing: Text(
                                  '${(t['rev'] as int) ~/ 1000}k · x${t['qty']}',
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ),
                      ],
                      const SizedBox(height: 24),
                      if ((p.report!['paymentMethods'] as List).isNotEmpty) ...[
                        Text('By Payment', style: AppTextStyles.labelLarge),
                        const SizedBox(height: 8),
                        ...(p.report!['paymentMethods'] as List).map(
                          (m) => ListTile(
                            title: Text(
                              '${m['method']}',
                              style: AppTextStyles.labelMedium,
                            ),
                            trailing: Text(
                              '${(m['rev'] as int) ~/ 1000}k · ${m['cnt']}',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ),
    );
  }

  Widget _chip(String label, bool sel, VoidCallback onTap) {
    return ChoiceChip(
      label: Text(label),
      selected: sel,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.primary,
      labelStyle: TextStyle(color: sel ? AppColors.white : AppColors.text),
    );
  }

  Widget _card(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            Text(
              label,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
