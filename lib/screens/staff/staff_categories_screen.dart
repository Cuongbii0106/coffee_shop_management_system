import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

class StaffCategoriesScreen extends StatelessWidget {
  const StaffCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final categories = [
      {'name': 'Espresso', 'count': 12, 'icon': Icons.coffee, 'color': Colors.brown},
      {'name': 'Latte', 'count': 8, 'icon': Icons.local_drink, 'color': Colors.lightBlue},
      {'name': 'Cappuccino', 'count': 6, 'icon': Icons.coffee_maker, 'color': Colors.brown.shade300},
      {'name': 'Cold Brew', 'count': 5, 'icon': Icons.ac_unit, 'color': Colors.blue},
      {'name': 'Frappe', 'count': 4, 'icon': Icons.icecream, 'color': Colors.pink},
      {'name': 'Food', 'count': 10, 'icon': Icons.fastfood, 'color': Colors.orange},
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: AppColors.text, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Categories',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              'Manage menu categories',
              style: TextStyle(
                color: AppColors.textMuted.withOpacity(0.8),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 20),
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.add, color: AppColors.white),
          ),
        ],
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: categories.length,
        separatorBuilder: (context, index) => const SizedBox(height: 16),
        itemBuilder: (context, index) {
          final cat = categories[index];
          return _buildCategoryCard(
            cat['name'] as String,
            cat['count'] as int,
            cat['icon'] as IconData,
            cat['color'] as Color,
          );
        },
      ),
    );
  }

  Widget _buildCategoryCard(String name, int count, IconData icon, Color iconColor) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.text,
                  ),
                ),
                Text(
                  '$count products',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          _buildActionButton(Icons.edit_outlined, AppColors.textMuted),
          const SizedBox(width: 8),
          _buildActionButton(Icons.delete_outline, AppColors.destructive),
        ],
      ),
    );
  }

  Widget _buildActionButton(IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 18, color: color),
    );
  }
}
