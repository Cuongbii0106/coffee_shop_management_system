import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';

class OrderData {
  final String id;
  final String orderNumber;
  final String date;
  final List<String> items;
  final double total;
  final String status; // pending, preparing, delivering, completed, cancelled

  const OrderData({
    required this.id,
    required this.orderNumber,
    required this.date,
    required this.items,
    required this.total,
    required this.status,
  });
}

class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _selectedNavIndex = 3; // Orders tab

  final List<OrderData> _orders = const [
    OrderData(
      id: '1',
      orderNumber: 'BRW-2026-1024',
      date: 'Jul 18, 2026 - 10:30 AM',
      items: ['Hazelnut Cappuccino', 'Classic Latte ×2', 'Vanilla Cold Brew'],
      total: 22.20,
      status: 'preparing',
    ),
    OrderData(
      id: '2',
      orderNumber: 'BRW-2026-1020',
      date: 'Jul 17, 2026 - 2:15 PM',
      items: ['Caramel Frappe', 'Butter Croissant'],
      total: 9.20,
      status: 'completed',
    ),
    OrderData(
      id: '3',
      orderNumber: 'BRW-2026-1015',
      date: 'Jul 16, 2026 - 8:00 AM',
      items: ['Iced Americano', 'Chocolate Muffin'],
      total: 7.60,
      status: 'delivering',
    ),
    OrderData(
      id: '4',
      orderNumber: 'BRW-2026-1008',
      date: 'Jul 14, 2026 - 11:45 AM',
      items: ['Matcha Latte', 'Salted Caramel Cold Brew'],
      total: 12.00,
      status: 'cancelled',
    ),
    OrderData(
      id: '5',
      orderNumber: 'BRW-2026-1001',
      date: 'Jul 12, 2026 - 9:30 AM',
      items: ['Classic Latte', 'Earl Grey Tea', 'Butter Croissant'],
      total: 11.50,
      status: 'completed',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  List<OrderData> _getOrdersByStatus(String status) {
    if (status == 'all') return _orders.toList();
    return _orders.where((o) => o.status == status).toList();
  }

  void _onNavItemTapped(int index) {
    if (index == 0) {
      Navigator.pushReplacementNamed(context, '/home');
    } else if (index == 2) {
      Navigator.pushNamed(context, '/cart');
    } else if (index == 4) {
      Navigator.pushReplacementNamed(context, '/profile');
    }
  }

  void _onTrackOrder(OrderData order) {
    Navigator.pushNamed(context, '/order-tracking');
  }

  void _onViewDetails(OrderData order) {
    Navigator.pushNamed(context, '/order-tracking');
  }

  void _onCancelOrder(OrderData order) {
    Navigator.pushNamed(context, '/order-tracking');
  }

  void _onReorder(OrderData order) {
    Navigator.pushNamed(context, '/home');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${order.items.first} added to cart'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.primary,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _onReview(OrderData order) {
    Navigator.pushNamed(context, '/write-review');
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'pending':
        return const Color(0xFFF59E0B);
      case 'preparing':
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

  String _getStatusLabel(String status) {
    return status[0].toUpperCase() + status.substring(1);
  }

  @override
  Widget build(BuildContext context) {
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
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildOrderList('all'),
                  _buildOrderList('pending'),
                  _buildOrderList('preparing'),
                  _buildOrderList('delivering'),
                  _buildOrderList('completed'),
                  _buildOrderList('cancelled'),
                ],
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
        indicatorSize: TabBarIndicatorSize.tab,
        labelColor: AppColors.white,
        unselectedLabelColor: AppColors.textMuted,
        labelStyle:
            AppTextStyles.labelSmall.copyWith(fontWeight: FontWeight.w700),
        unselectedLabelStyle: AppTextStyles.labelSmall,
        dividerColor: Colors.transparent,
        splashFactory: NoSplash.splashFactory,
        padding: const EdgeInsets.all(4),
        tabs: const [
          Tab(text: 'All'),
          Tab(text: 'Pending'),
          Tab(text: 'Preparing'),
          Tab(text: 'Delivering'),
          Tab(text: 'Completed'),
          Tab(text: 'Cancelled'),
        ],
      ),
    );
  }

  Widget _buildOrderList(String status) {
    final orders = _getOrdersByStatus(status);

    if (orders.isEmpty) {
      return Center(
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
              'Your $status orders will appear here.',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 100),
      itemCount: orders.length,
      separatorBuilder: (_, __) => const SizedBox(height: 14),
      itemBuilder: (context, index) {
        return _buildOrderCard(orders[index]);
      },
    );
  }

  Widget _buildOrderCard(OrderData order) {
    final statusColor = _getStatusColor(order.status);

    return Container(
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
                order.orderNumber,
                style: AppTextStyles.labelLarge.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _getStatusLabel(order.status),
                  style: AppTextStyles.labelSmall.copyWith(
                    color: statusColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            order.date,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            order.items.join(', '),
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.text,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total: \$${order.total.toStringAsFixed(2)}',
                style: AppTextStyles.labelMedium.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              Row(
                children: _buildOrderActions(order),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _buildOrderActions(OrderData order) {
    switch (order.status) {
      case 'pending':
        return [
          _buildActionButton('Cancel', AppColors.destructive,
              () => _onCancelOrder(order)),
          const SizedBox(width: 8),
          _buildActionButton(
              'Track', AppColors.primary, () => _onTrackOrder(order)),
        ];
      case 'preparing':
      case 'delivering':
        return [
          _buildActionButton(
              'Track', AppColors.primary, () => _onTrackOrder(order)),
        ];
      case 'completed':
        return [
          _buildActionButton(
              'Review', AppColors.accent, () => _onReview(order)),
          const SizedBox(width: 8),
          _buildActionButton(
              'Reorder', AppColors.primary, () => _onReorder(order)),
        ];
      case 'cancelled':
        return [
          _buildActionButton(
              'Reorder', AppColors.primary, () => _onReorder(order)),
        ];
      default:
        return [
          _buildActionButton('View Details', AppColors.primary,
              () => _onViewDetails(order)),
        ];
    }
  }

  Widget _buildActionButton(String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: AppTextStyles.labelSmall.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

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
              _buildNavItem(
                  0, Icons.home_outlined, Icons.home, 'Home'),
              _buildNavItem(
                  1, Icons.coffee_outlined, Icons.coffee, 'Menu'),
              _buildNavItem(2, Icons.shopping_cart_outlined,
                  Icons.shopping_cart, 'Cart'),
              _buildNavItem(3, Icons.receipt_long, Icons.receipt_long, 'Orders'),
              _buildNavItem(
                  4, Icons.person_outline, Icons.person, 'Profile'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(
      int index, IconData icon, IconData activeIcon, String label) {
    final isSelected = _selectedNavIndex == index;
    return GestureDetector(
      onTap: () => _onNavItemTapped(index),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 64,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isSelected ? activeIcon : icon,
              color: isSelected ? AppColors.primary : AppColors.textMuted,
              size: 26,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? AppColors.primary : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
