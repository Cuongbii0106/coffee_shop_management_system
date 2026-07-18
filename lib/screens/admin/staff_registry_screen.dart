import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../providers/admin_staff_provider.dart';
import '../../providers/auth_provider.dart';

class StaffRegistryScreen extends StatefulWidget {
  const StaffRegistryScreen({super.key});

  @override
  State<StaffRegistryScreen> createState() => _StaffRegistryScreenState();
}

class _StaffRegistryScreenState extends State<StaffRegistryScreen> {
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final eid = context.read<AuthProvider>().currentEmployee?.id;
    if (eid != null) context.read<AdminStaffProvider>().initForAdmin(eid);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Color _sc(String s) {
    switch (s) {
      case 'active':
        return Colors.green;
      case 'locked':
        return AppColors.destructive;
      case 'disabled':
        return Colors.grey;
      default:
        return AppColors.textMuted;
    }
  }

  void _showForm({Map<String, dynamic>? existing}) {
    final nameCtrl = TextEditingController(text: existing?['full_name'] ?? '');
    final codeCtrl = TextEditingController(
      text: existing?['employee_code'] ?? '',
    );
    final emailCtrl = TextEditingController(text: existing?['email'] ?? '');
    final phoneCtrl = TextEditingController(text: existing?['phone'] ?? '');
    final passCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    int roleId = existing?['role_id'] as int? ?? 1;
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            20,
            24,
            20 + MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    existing != null ? 'Edit Employee' : 'Create Employee',
                    style: AppTextStyles.sectionTitle.copyWith(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 20),
                  _f(
                    'Full Name',
                    nameCtrl,
                    validator: (v) =>
                        v?.trim().isEmpty == true ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  if (existing == null)
                    _f(
                      'Employee Code',
                      codeCtrl,
                      validator: (v) =>
                          v?.trim().isEmpty == true ? 'Required' : null,
                    ),
                  const SizedBox(height: 12),
                  _f(
                    'Email',
                    emailCtrl,
                    kt: TextInputType.emailAddress,
                    validator: (v) {
                      final t = v?.trim();
                      if (t == null || t.isEmpty) return 'Required';
                      if (!RegExp(
                        r'^[\w\-\.]+@([\w\-]+\.)+[\w\-]{2,4}$',
                      ).hasMatch(t))
                        return 'Invalid email';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  _f(
                    'Phone',
                    phoneCtrl,
                    kt: TextInputType.phone,
                    validator: (v) {
                      final t = v?.trim();
                      if (t == null || t.isEmpty) return 'Required';
                      if (!RegExp(r'^\+?\d{7,15}$').hasMatch(t))
                        return 'Invalid phone';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    value: roleId,
                    decoration: const InputDecoration(
                      labelText: 'Role',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 1, child: Text('Staff')),
                      DropdownMenuItem(value: 2, child: Text('Manager')),
                    ],
                    onChanged: (v) => setS(() => roleId = v ?? 1),
                  ),
                  if (existing == null) ...[
                    const SizedBox(height: 12),
                    _f(
                      'Password',
                      passCtrl,
                      obscure: true,
                      validator: (v) =>
                          (v ?? '').length < 8 ? 'Min 8 characters' : null,
                    ),
                    const SizedBox(height: 12),
                    _f(
                      'Confirm Password',
                      confirmCtrl,
                      obscure: true,
                      validator: (v) =>
                          v != passCtrl.text ? 'Passwords do not match' : null,
                    ),
                  ],
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: ctx.watch<AdminStaffProvider>().isSaving
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              final p = ctx.read<AdminStaffProvider>();
                              bool ok;
                              if (existing != null) {
                                ok = await p.update(
                                  id: existing['id'] as int,
                                  name: nameCtrl.text.trim(),
                                  email: emailCtrl.text.trim(),
                                  phone: phoneCtrl.text.trim(),
                                  roleId: roleId,
                                );
                              } else {
                                final id = await p.create(
                                  name: nameCtrl.text.trim(),
                                  code: codeCtrl.text.trim(),
                                  email: emailCtrl.text.trim(),
                                  phone: phoneCtrl.text.trim(),
                                  roleId: roleId,
                                  password: passCtrl.text,
                                );
                                ok = id != null;
                              }
                              if (ctx.mounted) {
                                if (ok) {
                                  Navigator.pop(ctx);
                                } else {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(
                                      content: Text(p.error ?? 'Failed.'),
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                }
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        disabledBackgroundColor: AppColors.primary.withValues(
                          alpha: 0.6,
                        ),
                      ),
                      child: ctx.watch<AdminStaffProvider>().isSaving
                          ? const CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.white,
                            )
                          : Text(
                              existing != null ? 'Update' : 'Create',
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
        ),
      ),
    );
  }

  Widget _f(
    String label,
    TextEditingController ctrl, {
    TextInputType? kt,
    String? Function(String?)? validator,
    bool obscure = false,
  }) {
    return TextFormField(
      controller: ctrl,
      obscureText: obscure,
      keyboardType: kt,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    );
  }

  void _action(int id, String act, String? reason) {
    showDialog(
      context: context,
      builder: (ctx) {
        final rc = TextEditingController();
        return AlertDialog(
          backgroundColor: AppColors.card,
          title: Text('$act Employee'),
          content: TextField(
            controller: rc,
            decoration: const InputDecoration(
              hintText: 'Reason (required)',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (rc.text.trim().isEmpty) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(
                      content: Text('Reason required.'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                  return;
                }
                Navigator.pop(ctx);
                final p = context.read<AdminStaffProvider>();
                bool ok = false;
                switch (act) {
                  case 'Lock':
                    ok = await p.lockEmployee(id, rc.text.trim());
                    break;
                  case 'Unlock':
                    ok = await p.unlockEmployee(id, rc.text.trim());
                    break;
                  case 'Disable':
                    ok = await p.disableEmployee(id, rc.text.trim());
                    break;
                  case 'Enable':
                    ok = await p.enableEmployee(id, rc.text.trim());
                    break;
                }
                if (mounted)
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(ok ? 'Success.' : (p.error ?? 'Failed.')),
                      behavior: SnackBarBehavior.floating,
                      backgroundColor: ok
                          ? AppColors.success
                          : AppColors.destructive,
                    ),
                  );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
              ),
              child: const Text('Confirm'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<AdminStaffProvider>();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Staff Registry', style: AppTextStyles.sectionTitle),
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
                    onChanged: (v) => p.setKeyword(v),
                    decoration: InputDecoration(
                      hintText: 'Search...',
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
                  value: p.filter,
                  items: const [
                    DropdownMenuItem(value: 'all', child: Text('All')),
                    DropdownMenuItem(value: 'active', child: Text('Active')),
                    DropdownMenuItem(value: 'locked', child: Text('Locked')),
                    DropdownMenuItem(
                      value: 'disabled',
                      child: Text('Disabled'),
                    ),
                  ],
                  onChanged: (v) => p.setFilter(v ?? 'all'),
                ),
              ],
            ),
          ),
          Expanded(
            child: p.isLoading
                ? const Center(child: CircularProgressIndicator())
                : p.employees.isEmpty
                ? Center(
                    child: Text(
                      'No employees.',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: () => p.load(),
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                      itemCount: p.employees.length,
                      itemBuilder: (_, i) {
                        final e = p.employees[i];
                        final s = e['status'] as String;
                        final sc = _sc(s);
                        return Card(
                          color: AppColors.card,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: AppColors.input,
                              child: Text(
                                (e['full_name'] as String? ?? '?')[0]
                                    .toUpperCase(),
                                style: TextStyle(color: AppColors.primary),
                              ),
                            ),
                            title: Text(
                              '${e['full_name']} · ${e['employee_code']}',
                              style: AppTextStyles.labelMedium.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              '${e['role_name']} · ${e['email']}',
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textMuted,
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: sc.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    s,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: sc,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.edit,
                                    size: 18,
                                    color: AppColors.primary,
                                  ),
                                  onPressed: () => _showForm(existing: e),
                                ),
                                if (s == 'active')
                                  IconButton(
                                    icon: const Icon(
                                      Icons.lock,
                                      size: 18,
                                      color: AppColors.destructive,
                                    ),
                                    onPressed: () =>
                                        _action(e['id'] as int, 'Lock', null),
                                  ),
                                if (s == 'locked')
                                  IconButton(
                                    icon: const Icon(
                                      Icons.lock_open,
                                      size: 18,
                                      color: Colors.green,
                                    ),
                                    onPressed: () =>
                                        _action(e['id'] as int, 'Unlock', null),
                                  ),
                                if (s != 'disabled')
                                  IconButton(
                                    icon: const Icon(
                                      Icons.block,
                                      size: 18,
                                      color: Colors.grey,
                                    ),
                                    onPressed: () => _action(
                                      e['id'] as int,
                                      'Disable',
                                      null,
                                    ),
                                  ),
                                if (s == 'disabled')
                                  IconButton(
                                    icon: const Icon(
                                      Icons.check_circle,
                                      size: 18,
                                      color: Colors.green,
                                    ),
                                    onPressed: () =>
                                        _action(e['id'] as int, 'Enable', null),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showForm(),
        backgroundColor: AppColors.primary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
