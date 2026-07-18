import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../providers/auth_provider.dart';
import '../../providers/staff_promotion_provider.dart';

class StaffCreateDiscountScreen extends StatefulWidget {
  const StaffCreateDiscountScreen({super.key});

  @override
  State<StaffCreateDiscountScreen> createState() =>
      _StaffCreateDiscountScreenState();
}

class _StaffCreateDiscountScreenState extends State<StaffCreateDiscountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeCtrl = TextEditingController();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _valueCtrl = TextEditingController();
  final _minOrderCtrl = TextEditingController();
  final _maxDiscountCtrl = TextEditingController();
  final _usageLimitCtrl = TextEditingController();
  String _type = 'percentage';
  DateTime _start = DateTime.now().toUtc();
  DateTime _end = DateTime.now().toUtc().add(const Duration(days: 30));
  bool _active = true;
  int? _editId;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final eid = context.read<AuthProvider>().currentEmployee?.id;
      final args = ModalRoute.of(context)?.settings.arguments;
      final editId = args is int ? args : null;
      if (editId != null) {
        _editId = editId;
        final p = context.read<StaffPromotionProvider>();
        p.initForEmployee(eid!).then((_) {
          final promo = p.promotions.firstWhere(
            (x) => x.id == editId,
            orElse: () => throw '',
          );
          _codeCtrl.text = promo.code;
          _titleCtrl.text = promo.title;
          _descCtrl.text = promo.description ?? '';
          _valueCtrl.text = promo.discountValue.toString();
          _minOrderCtrl.text = promo.minOrderValue.toString();
          _maxDiscountCtrl.text = (promo.maxDiscount ?? '').toString();
          _usageLimitCtrl.text = (promo.usageLimit ?? '').toString();
          _type = promo.discountType;
          _start = DateTime.parse(promo.startAt);
          _end = DateTime.parse(promo.endAt);
          _active = promo.isActive;
          setState(() => _loaded = true);
        });
      } else {
        context.read<StaffPromotionProvider>().initForEmployee(eid ?? 0);
        setState(() => _loaded = true);
      }
    });
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _valueCtrl.dispose();
    _minOrderCtrl.dispose();
    _maxDiscountCtrl.dispose();
    _usageLimitCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate(bool isStart) async {
    final d = await showDatePicker(
      context: context,
      initialDate: isStart ? _start : _end,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (d != null) {
      final t = isStart
          ? TimeOfDay.fromDateTime(_start)
          : TimeOfDay.fromDateTime(_end);
      final newDt = DateTime(d.year, d.month, d.day, t.hour, t.minute);
      setState(() {
        if (isStart)
          _start = newDt;
        else
          _end = newDt;
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final p = context.read<StaffPromotionProvider>();
    final val = int.tryParse(_valueCtrl.text.trim()) ?? 0;
    final min = int.tryParse(_minOrderCtrl.text.trim()) ?? 0;
    final max = _maxDiscountCtrl.text.trim().isEmpty
        ? null
        : int.tryParse(_maxDiscountCtrl.text.trim());
    final limit = _usageLimitCtrl.text.trim().isEmpty
        ? null
        : int.tryParse(_usageLimitCtrl.text.trim());
    bool ok;
    if (_editId != null) {
      ok = await p.update(
        id: _editId!,
        code: _codeCtrl.text,
        title: _titleCtrl.text,
        desc: _descCtrl.text,
        type: _type,
        value: val,
        minOrder: min,
        maxDiscount: max,
        start: _start,
        end: _end,
        limit: limit,
        active: _active,
      );
    } else {
      final id = await p.create(
        code: _codeCtrl.text,
        title: _titleCtrl.text,
        desc: _descCtrl.text,
        type: _type,
        value: val,
        minOrder: min,
        maxDiscount: max,
        start: _start,
        end: _end,
        limit: limit,
        active: _active,
      );
      ok = id != null;
    }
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

  @override
  Widget build(BuildContext context) {
    if (!_loaded)
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text('...')),
        body: const Center(child: CircularProgressIndicator()),
      );
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          _editId != null ? 'Edit Discount' : 'Create Discount',
          style: AppTextStyles.sectionTitle,
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _f(
                'Code',
                _codeCtrl,
                validator: (v) => v?.trim().isEmpty == true ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              _f(
                'Title',
                _titleCtrl,
                validator: (v) => v?.trim().isEmpty == true ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              _f('Description (optional)', _descCtrl, maxLines: 2),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _type,
                decoration: const InputDecoration(
                  labelText: 'Type',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'percentage',
                    child: Text('Percentage'),
                  ),
                  DropdownMenuItem(value: 'fixed', child: Text('Fixed')),
                ],
                onChanged: (v) => setState(() => _type = v ?? 'percentage'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _f(
                      'Value',
                      _valueCtrl,
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        final n = int.tryParse(v ?? '');
                        return (n == null || n <= 0) ? 'Must be > 0' : null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _f(
                      'Min Order (VND)',
                      _minOrderCtrl,
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              if (_type == 'percentage') ...[
                const SizedBox(height: 12),
                _f(
                  'Max Discount (VND, optional)',
                  _maxDiscountCtrl,
                  keyboardType: TextInputType.number,
                ),
              ],
              const SizedBox(height: 12),
              _f(
                'Usage Limit (optional)',
                _usageLimitCtrl,
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),
              ListTile(
                title: const Text('Start'),
                subtitle: Text(_start.toString().substring(0, 16)),
                onTap: () => _pickDate(true),
              ),
              ListTile(
                title: const Text('End'),
                subtitle: Text(_end.toString().substring(0, 16)),
                onTap: () => _pickDate(false),
              ),
              SwitchListTile(
                title: const Text('Active'),
                value: _active,
                onChanged: (v) => setState(() => _active = v),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: context.watch<StaffPromotionProvider>().isSaving
                      ? null
                      : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    disabledBackgroundColor: AppColors.primary.withValues(
                      alpha: 0.6,
                    ),
                  ),
                  child: context.watch<StaffPromotionProvider>().isSaving
                      ? const CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.white,
                        )
                      : Text(
                          _editId != null ? 'Update' : 'Create',
                          style: AppTextStyles.button.copyWith(
                            color: AppColors.white,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _f(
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
