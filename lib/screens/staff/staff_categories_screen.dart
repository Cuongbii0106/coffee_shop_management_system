import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../data/models/category_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/staff_menu_provider.dart';

class StaffCategoriesScreen extends StatefulWidget {
  const StaffCategoriesScreen({super.key});

  @override
  State<StaffCategoriesScreen> createState() => _StaffCategoriesScreenState();
}

class _StaffCategoriesScreenState extends State<StaffCategoriesScreen> {
  @override
  void initState() {
    super.initState();
    final eid = context.read<AuthProvider>().currentEmployee?.id;
    if (eid != null) context.read<StaffMenuProvider>().initForEmployee(eid);
  }

  void _showDialog({CategoryModel? existing}) {
    final ctrl = TextEditingController(text: existing?.name ?? '');
    final formKey = GlobalKey<FormState>();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          existing != null ? 'Edit Category' : 'Add Category',
          style: AppTextStyles.sectionTitle,
        ),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: ctrl,
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Category Name'),
            validator: (v) => v?.trim().isEmpty == true ? 'Required' : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              final p = context.read<StaffMenuProvider>();
              bool ok;
              if (existing != null) {
                ok = await p.updateCategory(
                  existing.copyWith(name: ctrl.text.trim()),
                );
              } else {
                ok = await p.createCategory(ctrl.text.trim());
              }
              if (ctx.mounted) Navigator.pop(ctx);
              if (mounted && !ok) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(p.error ?? 'Failed.'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _statusAction(CategoryModel cat, String newStatus) async {
    final p = context.read<StaffMenuProvider>();
    final ok = await p.changeCategoryStatus(cat.id!, newStatus);
    if (mounted && !ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(p.error ?? 'Failed.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<StaffMenuProvider>();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Categories', style: AppTextStyles.sectionTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showDialog(),
          ),
        ],
      ),
      body: p.isLoading
          ? const Center(child: CircularProgressIndicator())
          : p.categories.isEmpty
          ? Center(
              child: Text(
                'No categories.',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: p.categories.length,
              itemBuilder: (_, i) {
                final cat = p.categories[i];
                final isVisible = cat.status == 'visible';
                return Card(
                  color: AppColors.card,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: ListTile(
                    title: Text(
                      cat.name,
                      style: AppTextStyles.labelMedium.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      cat.status,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                    trailing: PopupMenuButton<String>(
                      onSelected: (v) {
                        if (v == 'edit')
                          _showDialog(existing: cat);
                        else
                          _statusAction(
                            cat,
                            v == 'hide' ? 'hidden' : 'visible',
                          );
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(value: 'edit', child: Text('Edit')),
                        PopupMenuItem(
                          value: isVisible ? 'hide' : 'show',
                          child: Text(isVisible ? 'Hide' : 'Show'),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
