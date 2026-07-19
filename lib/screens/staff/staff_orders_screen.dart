import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../providers/staff_order_provider.dart';

class StaffOrdersScreen extends StatefulWidget {
  const StaffOrdersScreen({super.key});

  @override
  State<StaffOrdersScreen> createState() => _StaffOrdersScreenState();
}

class _StaffOrdersScreenState extends State<StaffOrdersScreen> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;

  static const _tabs = [
    'all',
    'pending_confirmation',
    'confirmed',
    'preparing',
    'ready',
    'delivering',
    'completed',
    'cancelled',
  ];
  static const _labels = [
    'All',
    'Pending',
    'Confirmed',
    'Preparing',
    'Ready',
    'Delivering',
    'Completed',
    'Cancelled',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final args = ModalRoute.of(context)?.settings.arguments;
      final filter = args is String ? args : 'all';
      final p = context.read<StaffOrderProvider>();
      p.setFilter(filter);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearch(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      context.read<StaffOrderProvider>().setKeyword(v.trim());
    });
  }

  Color _sc(String s) {
    if (s.contains('confirm')) return Colors.orange;
    if (s == 'confirmed') return Colors.orange;
    if (s == 'preparing' || s == 'ready') return const Color(0xFF3B82F6);
    if (s == 'delivering') return const Color(0xFF8B5CF6);
    if (s == 'completed') return Colors.green;
    if (s == 'cancelled') return AppColors.destructive;
    return AppColors.textMuted;
  }

  String _label(String s) => s
      .replaceAll('_', ' ')
      .split(' ')
      .map((w) => w[0].toUpperCase() + w.substring(1))
      .join(' ');

  @override
  Widget build(BuildContext context) {
    final p = context.watch<StaffOrderProvider>();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text('Orders', style: AppTextStyles.sectionTitle)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              controller: _searchCtrl,
              onChanged: _onSearch,
              style: AppTextStyles.input,
              decoration: InputDecoration(
                hintText: 'Search order code, customer...',
                prefixIcon: const Icon(
                  Icons.search,
                  color: AppColors.textMuted,
                ),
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
            height: 50,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              itemCount: _tabs.length,
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ChoiceChip(
                  label: Text(_labels[i]),
                  selected: p.filter == _tabs[i],
                  onSelected: (_) => p.setFilter(_tabs[i]),
                  selectedColor: AppColors.primary,
                  labelStyle: TextStyle(
                    color: p.filter == _tabs[i]
                        ? AppColors.white
                        : AppColors.text,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: p.isLoading
                ? const Center(child: CircularProgressIndicator())
                : p.orders.isEmpty
                ? Center(
                    child: Text(
                      'No orders found.',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: () => p.refreshAll(),
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      itemCount: p.orders.length,
                      itemBuilder: (_, i) {
                        final o = p.orders[i];
                        final sc = _sc(o['order_status'] as String? ?? '');
                        final orderId = (o['id'] as num?)?.toInt();
                        return GestureDetector(
                          onTap: () {
                            if (orderId == null) return;
                            Navigator.pushNamed(
                              context,
                              '/staff/order-detail',
                              arguments: orderId,
                            );
                          },
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.card,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: AppColors.input,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.receipt,
                                    color: AppColors.textMuted,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        o['order_code'] as String,
                                        style: AppTextStyles.labelMedium
                                            .copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                      Text(
                                        '${o['customer_name']} · ${o['customer_phone']}',
                                        style: AppTextStyles.bodySmall.copyWith(
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: sc.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    _label(o['order_status'] as String? ?? ''),
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: sc,
                                    ),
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
