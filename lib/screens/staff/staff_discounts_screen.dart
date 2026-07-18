import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../data/models/promotion_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/staff_promotion_provider.dart';

class StaffDiscountsScreen extends StatefulWidget {
  const StaffDiscountsScreen({super.key});

  @override
  State<StaffDiscountsScreen> createState() => _StaffDiscountsScreenState();
}

class _StaffDiscountsScreenState extends State<StaffDiscountsScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final eid = context.read<AuthProvider>().currentEmployee?.id;
    if (eid != null)
      context.read<StaffPromotionProvider>().initForEmployee(eid);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  String _statusLabel(PromotionModel p) {
    if (p.status != 'active') return 'Inactive';
    if (p.isExpired) return 'Expired';
    if (p.isNotStarted) return 'Upcoming';
    return 'Active';
  }

  Color _statusColor(PromotionModel p) {
    if (p.status != 'active') return AppColors.textMuted;
    if (p.isExpired || p.isNotStarted) return Colors.orange;
    return Colors.green;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<StaffPromotionProvider>();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Discount Codes', style: AppTextStyles.sectionTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () =>
                Navigator.pushNamed(context, '/staff/discount/create'),
          ),
        ],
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
                    style: AppTextStyles.input,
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
                    DropdownMenuItem(value: 'active', child: Text('Active')),
                    DropdownMenuItem(
                      value: 'upcoming',
                      child: Text('Upcoming'),
                    ),
                    DropdownMenuItem(value: 'expired', child: Text('Expired')),
                    DropdownMenuItem(
                      value: 'inactive',
                      child: Text('Inactive'),
                    ),
                    DropdownMenuItem(value: 'all', child: Text('All')),
                  ],
                  onChanged: (v) => p.setFilter(v ?? 'active'),
                ),
              ],
            ),
          ),
          Expanded(
            child: p.isLoading
                ? const Center(child: CircularProgressIndicator())
                : p.promotions.isEmpty
                ? Center(
                    child: Text(
                      'No promotions.',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: () => p.load(),
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                      itemCount: p.promotions.length,
                      itemBuilder: (_, i) {
                        final promo = p.promotions[i];
                        return Card(
                          color: AppColors.card,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: ListTile(
                            title: Text(
                              promo.code,
                              style: AppTextStyles.labelMedium.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              '${promo.discountType == 'percentage' ? '${promo.discountValue}%' : '${promo.discountValue ~/ 1000}k'} · Min ${promo.minOrderValue ~/ 1000}k · ${_statusLabel(promo)}',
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
                                    color: _statusColor(
                                      promo,
                                    ).withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    _statusLabel(promo),
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: _statusColor(promo),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                GestureDetector(
                                  onTap: () {
                                    p.toggleActive(promo.id!);
                                  },
                                  child: Icon(
                                    promo.isActive
                                        ? Icons.toggle_on
                                        : Icons.toggle_off,
                                    color: promo.isActive
                                        ? Colors.green
                                        : AppColors.textMuted,
                                    size: 28,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                IconButton(
                                  icon: const Icon(
                                    Icons.edit,
                                    size: 18,
                                    color: AppColors.primary,
                                  ),
                                  onPressed: () => Navigator.pushNamed(
                                    context,
                                    '/staff/discount/edit',
                                    arguments: promo.id,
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
    );
  }
}
