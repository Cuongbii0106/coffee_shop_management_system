import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

  String _capitalize(String s) {
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1);
  }

  /// Only 'staff' and 'admin' are supported roles in this release.
  bool _isSupportedRole(String? roleName) {
    final rn = (roleName ?? '').trim().toLowerCase();
    return rn == 'staff' || rn == 'admin';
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

    // Load assignable roles from provider (only Staff while UC30 is Partial)
    final availableRoles = context.read<AdminStaffProvider>().availableRoles;
    // Default: existing supported role, or fallback to Staff for legacy repair
    final existingRole = existing?['role_name'] as String?;
    final defaultRole = (existingRole != null && _isSupportedRole(existingRole))
        ? existingRole
        : (availableRoles.isNotEmpty
              ? availableRoles.first['name'] as String
              : 'staff');
    String selectedRole = defaultRole;

    final formKey = GlobalKey<FormState>();
    bool isSubmitting = false;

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
                  // ── Error banner ──────────────────────────────────────
                  Builder(
                    builder: (ctx) {
                      final p = ctx.watch<AdminStaffProvider>();
                      if (p.errorMessage == null)
                        return const SizedBox.shrink();
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          border: Border.all(color: Colors.red.shade300),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.error_outline,
                              color: Colors.red.shade700,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                p.errorField == 'general'
                                    ? p.errorMessage!
                                    : 'Please correct the highlighted field.',
                                style: TextStyle(
                                  color: Colors.red.shade800,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  _f(
                    'Full Name',
                    nameCtrl,
                    errorTextBuilder: (ctx) =>
                        ctx.watch<AdminStaffProvider>().errorField == 'name'
                        ? ctx.watch<AdminStaffProvider>().errorMessage
                        : null,
                    onChanged: (v) => ctx
                        .read<AdminStaffProvider>()
                        .clearCreateError(field: 'name'),
                    validator: (v) =>
                        v?.trim().isEmpty == true ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  if (existing == null)
                    _f(
                      'Employee Code',
                      codeCtrl,
                      errorTextBuilder: (ctx) =>
                          ctx.watch<AdminStaffProvider>().errorField ==
                              'employeeCode'
                          ? ctx.watch<AdminStaffProvider>().errorMessage
                          : null,
                      onChanged: (v) => ctx
                          .read<AdminStaffProvider>()
                          .clearCreateError(field: 'employeeCode'),
                      validator: (v) =>
                          v?.trim().isEmpty == true ? 'Required' : null,
                    ),
                  const SizedBox(height: 12),
                  _f(
                    'Email',
                    emailCtrl,
                    kt: TextInputType.emailAddress,
                    errorTextBuilder: (ctx) =>
                        ctx.watch<AdminStaffProvider>().errorField == 'email'
                        ? ctx.watch<AdminStaffProvider>().errorMessage
                        : null,
                    onChanged: (v) => ctx
                        .read<AdminStaffProvider>()
                        .clearCreateError(field: 'email'),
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
                    errorTextBuilder: (ctx) =>
                        ctx.watch<AdminStaffProvider>().errorField == 'phone'
                        ? ctx.watch<AdminStaffProvider>().errorMessage
                        : null,
                    onChanged: (v) => ctx
                        .read<AdminStaffProvider>()
                        .clearCreateError(field: 'phone'),
                    validator: (v) {
                      final t = v?.trim();
                      if (t == null || t.isEmpty) return 'Required';
                      if (!RegExp(r'^\+?\d{7,15}$').hasMatch(t))
                        return 'Invalid phone';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  Builder(
                    builder: (ctx) {
                      final p = ctx.watch<AdminStaffProvider>();
                      return DropdownButtonFormField<String>(
                        value:
                            availableRoles.any((r) => r['name'] == selectedRole)
                            ? selectedRole
                            : null,
                        decoration: InputDecoration(
                          labelText: 'Role',
                          border: const OutlineInputBorder(),
                          errorText: p.errorField == 'role'
                              ? p.errorMessage
                              : null,
                        ),
                        items: availableRoles
                            .map(
                              (r) => DropdownMenuItem(
                                value: r['name'] as String,
                                child: Text(_capitalize(r['name'] as String)),
                              ),
                            )
                            .toList(),
                        onChanged: isSubmitting
                            ? null
                            : (v) {
                                setS(() => selectedRole = v ?? 'staff');
                                ctx.read<AdminStaffProvider>().clearCreateError(
                                  field: 'role',
                                );
                              },
                      );
                    },
                  ),
                  if (existing == null) ...[
                    const SizedBox(height: 12),
                    Builder(
                      builder: (ctx) {
                        final p = ctx.watch<AdminStaffProvider>();
                        return _f(
                          'Password',
                          passCtrl,
                          obscure: true,
                          errorTextBuilder: (ctx2) => p.errorField == 'password'
                              ? p.errorMessage
                              : null,
                          onChanged: (v) => ctx
                              .read<AdminStaffProvider>()
                              .clearCreateError(field: 'password'),
                          validator: (v) =>
                              (v ?? '').length < 6 ? 'Min 6 characters' : null,
                        );
                      },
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
                  Builder(
                    builder: (ctx) {
                      final p = ctx.watch<AdminStaffProvider>();
                      return SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: isSubmitting || p.isSaving
                              ? null
                              : () async {
                                  if (!formKey.currentState!.validate()) return;

                                  setS(() => isSubmitting = true);
                                  bool ok;
                                  if (existing != null) {
                                    ok = await p.update(
                                      id: existing['id'] as int,
                                      name: nameCtrl.text.trim(),
                                      email: emailCtrl.text.trim(),
                                      phone: phoneCtrl.text.trim(),
                                      roleName: selectedRole,
                                    );
                                  } else {
                                    final id = await p.create(
                                      name: nameCtrl.text.trim(),
                                      code: codeCtrl.text.trim(),
                                      email: emailCtrl.text.trim(),
                                      phone: phoneCtrl.text.trim(),
                                      roleName: selectedRole,
                                      password: passCtrl.text,
                                    );
                                    ok = id != null;
                                  }
                                  setS(() => isSubmitting = false);

                                  if (!ctx.mounted) return;
                                  if (ok) {
                                    Navigator.pop(ctx); // close form
                                    if (existing == null) {
                                      _showCredentialsDialog(
                                        code: codeCtrl.text.trim(),
                                        email: emailCtrl.text.trim(),
                                        password: passCtrl.text,
                                        role: _capitalize(selectedRole),
                                      );
                                    }
                                  }
                                  // On error: form stays open, errors shown via provider
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            disabledBackgroundColor: AppColors.primary
                                .withValues(alpha: 0.6),
                          ),
                          child: (isSubmitting || p.isSaving)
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
                      );
                    },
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
    String? Function(BuildContext)? errorTextBuilder,
    ValueChanged<String>? onChanged,
    bool obscure = false,
  }) {
    return Builder(
      builder: (ctx) {
        final serverError = errorTextBuilder?.call(ctx);
        return TextFormField(
          controller: ctrl,
          obscureText: obscure,
          keyboardType: kt,
          validator: validator,
          onChanged: onChanged != null ? (v) => onChanged(v) : null,
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(),
            errorText: serverError,
          ),
        );
      },
    );
  }

  /// UC31: Display initial credentials exactly once after staff creation.
  void _showCredentialsDialog({
    required String code,
    required String email,
    required String password,
    required String role,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.check_circle, color: AppColors.success, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Staff Account Created',
                style: AppTextStyles.sectionTitle.copyWith(fontSize: 18),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Initial login credentials:', style: AppTextStyles.bodyMedium),
            const SizedBox(height: 16),
            _credRow('Employee Code', code),
            const SizedBox(height: 8),
            _credRow('Login Email', email),
            const SizedBox(height: 8),
            _credRow('Initial Password', password),
            const SizedBox(height: 8),
            _credRow('Assigned Role', role),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.destructive.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.warning_amber,
                    color: AppColors.destructive,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Copy these credentials now. The password will not be shown again.',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.destructive,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Done'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Clipboard.setData(
                ClipboardData(
                  text:
                      'Employee Code: $code\nEmail: $email\nPassword: $password\nRole: $role',
                ),
              );
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Credentials copied to clipboard'),
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: AppColors.success,
                ),
              );
            },
            icon: const Icon(Icons.copy, size: 18),
            label: const Text('Copy'),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
          ),
        ],
      ),
    );
  }

  Widget _credRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.textMuted),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: AppTextStyles.labelMedium.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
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
                    DropdownMenuItem(value: 'staff', child: Text('Staff')),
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
                            subtitle: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    '${e['role_name']} · ${e['email']}',
                                    style: AppTextStyles.bodySmall.copyWith(
                                      color: AppColors.textMuted,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (!_isSupportedRole(
                                  e['role_name'] as String?,
                                ))
                                  Container(
                                    margin: const EdgeInsets.only(left: 6),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.destructive.withValues(
                                        alpha: 0.12,
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      'Unsupported role',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.destructive,
                                      ),
                                    ),
                                  ),
                              ],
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          debugPrint('[ADD_STAFF_TAP]');
          debugPrint('[STAFF_CREATE_FORM_OPEN]');
          _showForm();
        },
        backgroundColor: AppColors.primary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        icon: const Icon(Icons.person_add, color: Colors.white),
        label: const Text('Add Staff', style: TextStyle(color: Colors.white)),
      ),
    );
  }
}
