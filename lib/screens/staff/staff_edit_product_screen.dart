import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../providers/auth_provider.dart';
import '../../providers/staff_menu_provider.dart';

class StaffEditProductScreen extends StatefulWidget {
  const StaffEditProductScreen({super.key});

  @override
  State<StaffEditProductScreen> createState() => _StaffEditProductScreenState();
}

class _StaffEditProductScreenState extends State<StaffEditProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _imgCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _promoCtrl = TextEditingController();
  int? _catId;
  bool _feat = false, _best = false;
  List<Map<String, String>> _sizes = [];
  List<int> _toppingIds = [];
  int? _productId;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final eid = context.read<AuthProvider>().currentEmployee?.id;
      final pid = ModalRoute.of(context)?.settings.arguments as int?;
      if (pid != null && eid != null) {
        _productId = pid;
        final p = context.read<StaffMenuProvider>();
        p.initForEmployee(eid).then((_) => p.loadProductDetail(pid)).then((_) {
          if (!mounted) return;
          final d = p.selectedProductDetail;
          if (d == null) return;
          _nameCtrl.text = d['name'] as String? ?? '';
          _descCtrl.text = d['description'] as String? ?? '';
          _imgCtrl.text = d['image_path'] as String? ?? '';
          _priceCtrl.text = ((d['base_price'] as int?) ?? 0).toString();
          _promoCtrl.text =
              ((d['promotional_price'] as int?)?.toString() ?? '');
          _catId = d['category_id'] as int?;
          _feat = (d['is_featured'] as int?) == 1;
          _best = (d['is_best_seller'] as int?) == 1;
          _sizes = List<Map<String, String>>.from(p.editSizes);
          _toppingIds = List<int>.from(p.editToppingIds);
          setState(() => _loaded = true);
        });
      }
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _imgCtrl.dispose();
    _priceCtrl.dispose();
    _promoCtrl.dispose();
    super.dispose();
  }

  void _addSize() => setState(() => _sizes.add({'name': '', 'price': '0'}));
  void _removeSize(int i) => setState(() {
    if (_sizes.length > 1) _sizes.removeAt(i);
  });

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _productId == null) return;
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
    final ok = await p.updateProduct(
      productId: _productId!,
      name: _nameCtrl.text.trim(),
      desc: _descCtrl.text.trim(),
      img: _imgCtrl.text.trim(),
      catId: _catId!,
      base: base,
      promo: promo,
      best: _best,
      feat: _feat,
      sizes: sizes,
      toppings: _toppingIds,
    );
    if (mounted) {
      if (ok) {
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(p.error ?? 'Failed.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _showError(String m) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(m), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text('Edit Product')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final p = context.watch<StaffMenuProvider>();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Edit Product', style: AppTextStyles.sectionTitle),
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
              _field('Description', _descCtrl, maxLines: 3),
              const SizedBox(height: 12),
              _field('Image URL', _imgCtrl),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                value: _catId,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  border: OutlineInputBorder(),
                ),
                items: p.categories
                    .map(
                      (c) => DropdownMenuItem(value: c.id, child: Text(c.name)),
                    )
                    .toList(),
                onChanged: (v) => _catId = v,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _field(
                      'Base Price',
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
                      'Promo Price',
                      _promoCtrl,
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              SwitchListTile(
                title: const Text('Featured'),
                value: _feat,
                onChanged: (v) => setState(() => _feat = v),
              ),
              SwitchListTile(
                title: const Text('Best Seller'),
                value: _best,
                onChanged: (v) => setState(() => _best = v),
              ),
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
                        decoration: const InputDecoration(labelText: 'Price'),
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
              Text('Toppings', style: AppTextStyles.labelLarge),
              if (p.allToppings.isNotEmpty)
                Wrap(
                  spacing: 8,
                  children: p.allToppings
                      .map(
                        (t) => FilterChip(
                          label: Text(t.name),
                          selected: _toppingIds.contains(t.id),
                          onSelected: (sel) => setState(() {
                            if (sel)
                              _toppingIds.add(t.id!);
                            else
                              _toppingIds.remove(t.id);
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
                      : const Text('Update Product'),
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
