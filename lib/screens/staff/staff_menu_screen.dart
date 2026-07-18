import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../providers/auth_provider.dart';
import '../../providers/staff_menu_provider.dart';

class StaffMenuScreen extends StatefulWidget {
  const StaffMenuScreen({super.key});

  @override
  State<StaffMenuScreen> createState() => _StaffMenuScreenState();
}

class _StaffMenuScreenState extends State<StaffMenuScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final eid = context.read<AuthProvider>().currentEmployee?.id;
    if (eid != null) {
      context.read<StaffMenuProvider>().initForEmployee(eid);
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<StaffMenuProvider>();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Menu Management', style: AppTextStyles.sectionTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.category),
            onPressed: () => Navigator.pushNamed(context, '/staff/categories'),
          ),
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => Navigator.pushNamed(context, '/staff/product/add'),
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
                    onChanged: (v) {
                      p.keyword = v;
                      p.loadProducts();
                    },
                    style: AppTextStyles.input,
                    decoration: InputDecoration(
                      hintText: 'Search products...',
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
                  value: p.selectedStatus,
                  items: const [
                    DropdownMenuItem(value: 'all', child: Text('All')),
                    DropdownMenuItem(
                      value: 'in_stock',
                      child: Text('In Stock'),
                    ),
                    DropdownMenuItem(
                      value: 'out_of_stock',
                      child: Text('Out of Stock'),
                    ),
                    DropdownMenuItem(value: 'hidden', child: Text('Hidden')),
                    DropdownMenuItem(
                      value: 'discontinued',
                      child: Text('Discontinued'),
                    ),
                  ],
                  onChanged: (v) => p.setFilter(status: v),
                ),
              ],
            ),
          ),
          Expanded(
            child: p.isLoading
                ? const Center(child: CircularProgressIndicator())
                : p.products.isEmpty
                ? Center(
                    child: Text(
                      'No products.',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: () => p.loadProducts(),
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                      itemCount: p.products.length,
                      itemBuilder: (_, i) {
                        final pr = p.products[i];
                        final av = pr['availability_status'] as String;
                        return Card(
                          color: AppColors.card,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: ListTile(
                            leading: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                pr['image_path'] as String? ?? '',
                                width: 50,
                                height: 50,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const Icon(
                                  Icons.coffee,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ),
                            title: Text(
                              pr['name'] as String,
                              style: AppTextStyles.labelMedium.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              '${pr['category_name']} · ${(pr['base_price'] as int?) ?? 0 ~/ 1000}k · $av',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textMuted,
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (av != 'discontinued')
                                  IconButton(
                                    icon: Icon(
                                      av == 'in_stock'
                                          ? Icons.toggle_on
                                          : Icons.toggle_off,
                                      color: av == 'in_stock'
                                          ? Colors.green
                                          : Colors.orange,
                                    ),
                                    onPressed: () => p.toggleAvailability(
                                      pr['id'] as int,
                                      av != 'in_stock',
                                    ),
                                  ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.edit,
                                    color: AppColors.primary,
                                    size: 20,
                                  ),
                                  onPressed: () => Navigator.pushNamed(
                                    context,
                                    '/staff/product/edit',
                                    arguments: pr['id'],
                                  ),
                                ),
                              ],
                            ),
                            onTap: () => Navigator.pushNamed(
                              context,
                              '/staff/product/edit',
                              arguments: pr['id'],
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
