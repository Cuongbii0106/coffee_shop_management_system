import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import 'customer_order_detail_screen.dart';

class OrderSummary {
  final String id;
  final String title;
  final String status;
  final String date;
  final String amount;
  final Color statusColor;
  final String deliveryAddress;
  final String paymentMethod;
  final String estimatedTime;
  final String note;
  final List<String> items;

  const OrderSummary({
    required this.id,
    required this.title,
    required this.status,
    required this.date,
    required this.amount,
    required this.statusColor,
    required this.deliveryAddress,
    required this.paymentMethod,
    required this.estimatedTime,
    required this.note,
    required this.items,
  });
}

class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  final List<String> _filters = ['All', 'Preparing', 'Delivered', 'Completed'];
  String _selectedFilter = 'All';

  static const List<OrderSummary> _orders = [
    OrderSummary(
      id: '#1024',
      title: 'Hazelnut Cappuccino',
      status: 'Delivered',
      date: 'Today, 10:30',
      amount: '23.00',
      statusColor: AppColors.success,
      deliveryAddress: '123 Coffee Street, Hanoi',
      paymentMethod: 'Bank Transfer',
      estimatedTime: '10 - 15 mins',
      note: 'Leave at reception',
      items: ['Hazelnut Cappuccino', '2x Chocolate Muffin'],
    ),
    OrderSummary(
      id: '#1023',
      title: 'Classic Latte',
      status: 'Preparing',
      date: 'Yesterday',
      amount: '20.00',
      statusColor: AppColors.primary,
      deliveryAddress: '12 Tran Hung Dao, Da Nang',
      paymentMethod: 'Cash on Delivery',
      estimatedTime: '15 - 20 mins',
      note: 'Ring the bell',
      items: ['Classic Latte', '1x Croissant'],
    ),
    OrderSummary(
      id: '#1022',
      title: 'Vanilla Cold Brew',
      status: 'Completed',
      date: 'Jul 12',
      amount: '15.50',
      statusColor: AppColors.textMuted,
      deliveryAddress: '88 Le Duan, Ho Chi Minh',
      paymentMethod: 'Credit Card',
      estimatedTime: 'Delivered',
      note: 'No note',
      items: ['Vanilla Cold Brew'],
    ),
  ];

  void _onBack(BuildContext context) {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacementNamed(context, '/home');
    }
  }

  void _onFilterSelected(String filter) {
    setState(() {
      _selectedFilter = filter;
    });
  }

  List<OrderSummary> get _filteredOrders {
    if (_selectedFilter == 'All') {
      return _orders;
    }
    return _orders.where((order) => order.status == _selectedFilter).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context),
              const SizedBox(height: 20),
              _buildFilterTabs(),
              const SizedBox(height: 12),
              Text(
                'Recent Orders',
                style: AppTextStyles.sectionTitle.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView.separated(
                  itemCount: _filteredOrders.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final order = _filteredOrders[index];
                    return GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CustomerOrderDetailScreen(order: order),
                          ),
                        );
                      },
                      child: _buildOrderCard(order),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: () => _onBack(context),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.card,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(Icons.arrow_back, color: AppColors.text, size: 22),
          ),
        ),
        const SizedBox(width: 16),
        Text(
          'Order History',
          style: AppTextStyles.sectionTitle.copyWith(fontSize: 20, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _buildFilterTabs() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _filters.map((filter) {
          final isSelected = _selectedFilter == filter;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => _onFilterSelected(filter),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : AppColors.card,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  filter,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: isSelected ? AppColors.white : AppColors.text,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildOrderCard(OrderSummary order) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(order.id, style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w700)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: order.statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  order.status,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: order.statusColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(order.title, style: AppTextStyles.labelLarge.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(order.date, style: AppTextStyles.bodySmall.copyWith(color: AppColors.textMuted)),
              Text(order.amount, style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w700)),
            ],
          ),
        ],
      ),
    );
  }
}
