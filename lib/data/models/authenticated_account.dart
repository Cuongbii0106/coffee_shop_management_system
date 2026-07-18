import 'customer_model.dart';
import 'employee_model.dart';

/// Unified result of a successful login, whether Customer or Employee.
class AuthenticatedAccount {
  final int id;
  final String accountType; // 'customer' | 'employee'
  final String role; // 'customer' | 'staff' | 'manager' | 'admin'
  final String displayName;
  final String email;
  final String status;

  const AuthenticatedAccount({
    required this.id,
    required this.accountType,
    required this.role,
    required this.displayName,
    required this.email,
    required this.status,
  });

  bool get isCustomer => accountType == 'customer';
  bool get isEmployee => accountType == 'employee';
  bool get isStaff => accountType == 'employee' && role == 'staff';
  bool get isManager => accountType == 'employee' && role == 'manager';
  bool get isAdmin => accountType == 'employee' && role == 'admin';

  factory AuthenticatedAccount.fromCustomer(CustomerModel c) {
    return AuthenticatedAccount(
      id: c.id!,
      accountType: 'customer',
      role: 'customer',
      displayName: c.fullName,
      email: c.email,
      status: c.status,
    );
  }

  factory AuthenticatedAccount.fromEmployee(EmployeeModel e) {
    return AuthenticatedAccount(
      id: e.id!,
      accountType: 'employee',
      role: e.roleName ?? 'staff',
      displayName: e.fullName,
      email: e.email,
      status: e.status,
    );
  }
}
