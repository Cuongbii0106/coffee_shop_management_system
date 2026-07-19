import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/session/session_manager.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../data/models/order_model.dart';
import '../../data/repositories/feedback_repository.dart';
import '../../providers/order_provider.dart';

class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final int _selectedNavIndex = 3;

  static const _tabs = [
    'All',
    'Pending',
    'Preparing',
    'Delivering',
    'Completed',
    'Cancelled',
  ];
  static const _statusKeys = [
    'all',
    'pending',
    'preparing',
    'delivering',
    'completed',
    'cancelled',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        context.read<OrderProvider>().setFilter(
          _statusKeys[_tabController.index],
        );
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final cid = await SessionManager.getCustomerId();
      if (cid == null) {
        if (mounted) Navigator.pushReplacementNamed(context, '/login');
        return;
      }
      if (mounted) {
        await context.read<OrderProvider>().initializeForCustomer(cid);
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _onNavItemTapped(int index) {
    if (index == 0)
      Navigator.pushReplacementNamed(context, '/home');
    else if (index == 2)
      Navigator.pushNamed(context, '/cart');
    else if (index == 4)
      Navigator.pushReplacementNamed(context, '/profile');
  }

  Future<void> _onReviewTapped(OrderModel order) async {
    final cid = await SessionManager.getCustomerId();
    if (cid == null) return;
    // Get reviewable (distinct) product IDs from order_items
    final reviewable = await FeedbackRepository().getReviewableProductIds(
      cid,
      order.id!,
    );
    final reviewed = await FeedbackRepository().getReviewedProductIds(
      cid,
      order.id!,
    );
    final unreviewed = reviewable
        .where((pid) => !reviewed.contains(pid))
        .toList();
    if (unreviewed.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('All products in this order have been reviewed.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (unreviewed.length == 1) {
      // Go directly to review
      Navigator.pushNamed(
        context,
        '/write-review',
        arguments: {'orderId': order.id, 'productId': unreviewed.first},
      );
      return;
    }
    // Multiple — show picker
    _showProductPicker(order, unreviewed, reviewed);
  }

  void _showProductPicker(
    OrderModel order,
    List<int> unreviewed,
    Set<int> reviewed,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.muted,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Select Product to Review',
              style: AppTextStyles.sectionTitle.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            ...unreviewed.map((pid) {
              // We need product name; use simplified display
              return ListTile(
                leading: const Icon(Icons.coffee, color: AppColors.primary),
                title: Text('Product #$pid', style: AppTextStyles.labelMedium),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.pushNamed(
                    context,
                    '/write-review',
                    arguments: {'orderId': order.id, 'productId': pid},
                  );
                },
              );
            }),
            if (reviewed.isNotEmpty) ...[
              const Divider(),
              Text(
                'Already Reviewed',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
              ...reviewed.map(
                (pid) => ListTile(
                  leading: const Icon(
                    Icons.check_circle,
                    color: AppColors.success,
                    size: 22,
                  ),
                  title: Text(
                    'Product #$pid',
                    style: AppTextStyles.labelMedium.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  enabled: false,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'pending_confirmation':
        return 'Pending';
      case 'confirmed':
        return 'Confirmed';
      case 'preparing':
        return 'Preparing';
      case 'ready':
        return 'Ready';
      case 'delivering':
        return 'Delivering';
      case 'completed':
        return 'Completed';
      case 'cancelled':
        return 'Cancelled';
      default:
        return status;
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'pending_confirmation':
      case 'confirmed':
        return const Color(0xFFF59E0B);
      case 'preparing':
      case 'ready':
        return const Color(0xFF3B82F6);
      case 'delivering':
        return const Color(0xFF8B5CF6);
      case 'completed':
        return AppColors.success;
      case 'cancelled':
        return AppColors.destructive;
      default:
        return AppColors.textMuted;
    }
  }

  @override
  Widget build(BuildContext context) {
    final op = context.watch<OrderProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
              child: Text(
                'My Orders',
                style: AppTextStyles.sectionTitle.copyWith(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 16),
            _buildTabBar(),
            Expanded(
              child: op.isLoadingHistory
                  ? const Center(child: CircularProgressIndicator())
                  : op.errorMessage != null && op.orders.isEmpty
                  ? _buildError(op)
                  : op.orders.isEmpty
                  ? _buildEmpty()
                  : TabBarView(
                      controller: _tabController,
                      children: _tabs.map((_) {
                        // All tabs show filtered data from provider
                        return RefreshIndicator(
                          onRefresh: () => op.loadOrderHistory(),
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(24, 12, 24, 100),
                            itemCount: op.orders.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 14),
                            itemBuilder: (_, i) => _buildCard(op.orders[i]),
                          ),
                        );
                      }).toList(),
                    ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildTabBar() {
    return Container(
      height: 44,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: TabBar(
        controller: _tabController,
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        indicator: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(20),
        ),
        labelColor: AppColors.white,
        unselectedLabelColor: AppColors.textMuted,
        labelStyle: AppTextStyles.labelSmall.copyWith(
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: AppTextStyles.labelSmall,
        dividerColor: Colors.transparent,
        padding: const EdgeInsets.all(4),
        tabs: _tabs.map((t) => Tab(text: t)).toList(),
      ),
    );
  }

  Widget _buildCard(OrderModel order) {
    final sc = _statusColor(order.orderStatus);
    return GestureDetector(
      onTap: () =>
          Navigator.pushNamed(context, '/order-tracking', arguments: order.id),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  order.orderCode,
                  style: AppTextStyles.labelLarge.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: sc.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _statusLabel(order.orderStatus),
                    style: AppTextStyles.labelSmall.copyWith(
                      color: sc,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              order.createdAt.substring(0, 16),
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '${order.paymentMethod} · ${_statusLabel(order.paymentStatus)}',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total: ${(order.totalAmount ~/ 1000)}k',
                  style: AppTextStyles.labelMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                Row(
                  children: [
                    if (order.orderStatus == OrderStatus.pendingConfirmation)
                      GestureDetector(
                        onTap: () => Navigator.pushNamed(
                          context,
                          '/order-tracking',
                          arguments: order.id,
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'Track',
                            style: AppTextStyles.labelSmall.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    if (order.orderStatus == OrderStatus.completed) ...[
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => _onReviewTapped(order),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.accent.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'Review',
                            style: AppTextStyles.labelSmall.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildError(OrderProvider op) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.destructive.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.error_outline,
                color: AppColors.destructive,
                size: 40,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Failed to Load Orders',
              style: AppTextStyles.sectionTitle.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              op.errorMessage ?? 'Something went wrong.',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textMuted,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: 200,
              height: 48,
              child: ElevatedButton(
                onPressed: () => op.loadOrderHistory(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text('Retry'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return RefreshIndicator(
      onRefresh: () => context.read<OrderProvider>().loadOrderHistory(),
      child: ListView(
        children: [
          SizedBox(
            height: MediaQuery.of(context).size.height * 0.5,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      color: AppColors.input,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.receipt_long_outlined,
                      color: AppColors.textMuted,
                      size: 44,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'No Orders',
                    style: AppTextStyles.sectionTitle.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Your orders will appear here.',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Bottom Nav ──────────────────────────────────────────────────────
  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Container(
          height: 72,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _navItem(0, Icons.home_outlined, Icons.home, 'Home'),
              _navItem(1, Icons.coffee_outlined, Icons.coffee, 'Menu'),
              _navItem(
                2,
                Icons.shopping_cart_outlined,
                Icons.shopping_cart,
                'Cart',
              ),
              _navItem(3, Icons.receipt_long, Icons.receipt_long, 'Orders'),
              _navItem(4, Icons.person_outline, Icons.person, 'Profile'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navItem(int index, IconData icon, IconData activeIcon, String label) {
    final sel = _selectedNavIndex == index;
    return GestureDetector(
      onTap: () => _onNavItemTapped(index),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 64,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              sel ? activeIcon : icon,
              color: sel ? AppColors.primary : AppColors.textMuted,
              size: 26,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: sel ? FontWeight.w600 : FontWeight.w500,
                color: sel ? AppColors.primary : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
