import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import 'staff_create_discount_screen.dart';

class StaffDiscountsScreen extends StatefulWidget {
  const StaffDiscountsScreen({super.key});

  @override
  State<StaffDiscountsScreen> createState() => _StaffDiscountsScreenState();
}

class _StaffDiscountsScreenState extends State<StaffDiscountsScreen> {
  String _selectedTab = 'Active';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text(
          'Discount Codes',
          style: TextStyle(
            color: AppColors.text,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: false,
        // Assuming this might be opened via bottom nav or a link, leaving default back button if automatically applied
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTabs(),
          const SizedBox(height: 16),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                if (_selectedTab == 'Active') ...[
                  _buildDiscountCard(
                    code: 'BREW2FREE',
                    description: 'Buy 2 Get 1 · Until Dec 31',
                    used: 47,
                    total: 100,
                    isActive: true,
                  ),
                  const SizedBox(height: 16),
                  _buildDiscountCard(
                    code: 'WELCOME15',
                    description: '15% Off · Until Jan 15',
                    used: 28,
                    total: 50,
                    isActive: true,
                  ),
                ] else ...[
                  _buildDiscountCard(
                    code: 'FLASH50',
                    description: '50% Off · Expired Nov 30',
                    used: 100,
                    total: 100,
                    isActive: false,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const StaffCreateDiscountScreen(),
            ),
          );
        },
        backgroundColor: AppColors.primary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.add, color: AppColors.white, size: 28),
      ),
    );
  }

  Widget _buildTabs() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          _buildTabItem('Active', 2),
          const SizedBox(width: 8),
          _buildTabItem('Expired', 1),
        ],
      ),
    );
  }

  Widget _buildTabItem(String status, int count) {
    final isSelected = _selectedTab == status;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedTab = status;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.muted,
          ),
        ),
        child: Text(
          '$status ($count)',
          style: TextStyle(
            color: isSelected ? AppColors.white : AppColors.textMuted,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildDiscountCard({
    required String code,
    required String description,
    required int used,
    required int total,
    required bool isActive,
  }) {
    double progress = used / total;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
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
                code,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                  color: AppColors.text,
                ),
              ),
              Switch(
                value: isActive,
                onChanged: (val) {},
                activeColor: AppColors.white,
                activeTrackColor: AppColors.primary,
              ),
            ],
          ),
          Text(
            description,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Usage',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textMuted,
                ),
              ),
              Text(
                '$used/$total',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppColors.text,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: progress,
            backgroundColor: AppColors.muted,
            color: AppColors.primary,
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () {},
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                side: const BorderSide(color: AppColors.text),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('Edit Code', style: TextStyle(color: AppColors.text, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}

