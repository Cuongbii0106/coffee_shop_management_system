import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/storage/local_image_storage.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/product_image.dart';
import '../../providers/auth_provider.dart';
import '../../providers/staff_menu_provider.dart';

class StaffAddProductScreen extends StatefulWidget {
  const StaffAddProductScreen({super.key});

  @override
  State<StaffAddProductScreen> createState() => _StaffAddProductScreenState();
}

class _StaffAddProductScreenState extends State<StaffAddProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _promoCtrl = TextEditingController();
  int? _selectedCatId;
  bool _featured = false, _bestseller = false;
  List<Map<String, String>> _sizes = [
    {'name': 'M', 'price': '0'},
  ];
  List<int> _selectedToppingIds = [];
  String? _selectedImagePath;

  @override
  void initState() {
    super.initState();
    final eid = context.read<AuthProvider>().currentEmployee?.id;
    if (eid != null) context.read<StaffMenuProvider>().initForEmployee(eid);
    final cats = context.read<StaffMenuProvider>().categories;
    if (cats.isNotEmpty) _selectedCatId = cats.first.id;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _priceCtrl.dispose();
    _promoCtrl.dispose();
    super.dispose();
  }

  void _addSize() => setState(() => _sizes.add({'name': '', 'price': '0'}));
  void _removeSize(int i) => setState(() {
    if (_sizes.length > 1) _sizes.removeAt(i);
  });

  Future<void> _pickImage(ImageSource source) async {
    final path = await LocalImageStorage.pickAndSave(source);
    if (path != null && mounted) {
      setState(() => _selectedImagePath = path);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final base = int.tryParse(_priceCtrl.text.trim()) ?? 0;
    final promo = _promoCtrl.text.trim().isEmpty
        ? null
        : int.tryParse(_promoCtrl.text.trim());
    final sizes = _sizes.where((s) => s['name']!.trim().isNotEmpty).toList();
    if (sizes.isEmpty) {
      _showError('At least one size is required.');
      return;
    }

    final p = context.read<StaffMenuProvider>();
    final id = await p.createProduct(
      name: _nameCtrl.text.trim(),
      desc: _descCtrl.text.trim(),
      img: _selectedImagePath,
      catId: _selectedCatId!,
      base: base,
      promo: promo,
      best: _bestseller,
      feat: _featured,
      sizes: sizes,
      toppings: _selectedToppingIds,
    );
    if (mounted) {
      if (id != null) {
        Navigator.pop(context, true);
      } else {
        _showError(p.error ?? 'Failed to create product.');
      }
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<StaffMenuProvider>();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Add Product', style: AppTextStyles.sectionTitle),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _field(
                'Product Name',
                _nameCtrl,
                validator: (v) => v?.trim().isEmpty == true ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              _field('Description (optional)', _descCtrl, maxLines: 3),
              const SizedBox(height: 12),
              // ── Image picker ────────────────────────────────────────
              const SizedBox(height: 4),
              Text(
                'Product Image',
                style: AppTextStyles.labelMedium.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () => _pickImage(ImageSource.gallery),
                child: Container(
                  width: double.infinity,
                  height: 160,
                  decoration: BoxDecoration(
                    color: AppColors.input,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.muted),
                  ),
                  child: _selectedImagePath != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(15),
                          child: ProductImage(
                            imagePath: _selectedImagePath,
                            fit: BoxFit.contain,
                          ),
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.add_a_photo,
                              size: 36,
                              color: AppColors.textMuted,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Tap to pick from Gallery',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              if (_selectedImagePath != null)
                TextButton.icon(
                  onPressed: () => setState(() => _selectedImagePath = null),
                  icon: const Icon(Icons.close, size: 16),
                  label: const Text('Remove'),
                ),
              // ── End image picker ────────────────────────────────────
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                value: _selectedCatId,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  border: OutlineInputBorder(),
                ),
                items: p.categories
                    .map(
                      (c) => DropdownMenuItem(value: c.id, child: Text(c.name)),
                    )
                    .toList(),
                onChanged: (v) => _selectedCatId = v,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _field(
                      'Base Price (VND)',
                      _priceCtrl,
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        final n = int.tryParse(v?.trim() ?? '');
                        return (n == null || n <= 0) ? 'Invalid' : null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _field(
                      'Promo Price (optional)',
                      _promoCtrl,
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                title: const Text('Featured'),
                value: _featured,
                onChanged: (v) => setState(() => _featured = v),
              ),
              SwitchListTile(
                title: const Text('Best Seller'),
                value: _bestseller,
                onChanged: (v) => setState(() => _bestseller = v),
              ),
              const SizedBox(height: 12),
              Text('Sizes', style: AppTextStyles.labelLarge),
              ..._sizes.asMap().entries.map(
                (e) => Row(
                  children: [
                    SizedBox(
                      width: 80,
                      child: TextField(
                        controller: TextEditingController(
                          text: e.value['name'],
                        ),
                        onChanged: (v) => _sizes[e.key] = {
                          'name': v,
                          'price': e.value['price']!,
                        },
                        decoration: const InputDecoration(labelText: 'Name'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 100,
                      child: TextField(
                        controller: TextEditingController(
                          text: e.value['price'],
                        ),
                        keyboardType: TextInputType.number,
                        onChanged: (v) => _sizes[e.key] = {
                          'name': e.value['name']!,
                          'price': v,
                        },
                        decoration: const InputDecoration(
                          labelText: 'Extra Price',
                        ),
                      ),
                    ),
                    if (_sizes.length > 1)
                      IconButton(
                        icon: const Icon(Icons.remove),
                        onPressed: () => _removeSize(e.key),
                      ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: _addSize,
                icon: const Icon(Icons.add),
                label: const Text('Add Size'),
              ),
              const SizedBox(height: 12),
              Text('Toppings', style: AppTextStyles.labelLarge),
              if (p.allToppings.isNotEmpty)
                Wrap(
                  spacing: 8,
                  children: p.allToppings
                      .map(
                        (t) => FilterChip(
                          label: Text(t.name),
                          selected: _selectedToppingIds.contains(t.id),
                          onSelected: (sel) => setState(() {
                            if (sel) {
                              _selectedToppingIds.add(t.id!);
                            } else {
                              _selectedToppingIds.remove(t.id);
                            }
                          }),
                        ),
                      )
                      .toList(),
                ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: p.isSaving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    disabledBackgroundColor: AppColors.primary.withValues(
                      alpha: 0.6,
                    ),
                  ),
                  child: p.isSaving
                      ? const CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.white,
                        )
                      : const Text('Save Product'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(
    String label,
    TextEditingController ctrl, {
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: ctrl,
      maxLines: maxLines,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    );
  }
}
