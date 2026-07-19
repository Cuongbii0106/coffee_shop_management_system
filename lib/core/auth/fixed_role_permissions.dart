/// Defines fixed read-only permissions per role.
/// SRS does not require dynamic RBAC; this is the single source of truth.
///
/// Only Customer, Staff, and Admin are predefined.
/// Manager (or any custom role) is NOT predefined — it is created via UC30
/// and its permissions are resolved at runtime from the roles table.
class FixedRolePermissions {
  FixedRolePermissions._();

  // ── All known permissions across every predefined role ───────────────

  static const List<String> allKnownPermissions = [
    'View Menu',
    'Place Order',
    'Cancel Own Order',
    'Process Orders',
    'Manage Products',
    'Manage Categories',
    'Manage Promotions',
    'View Reports',
    'Manage Customers',
    'Manage Employees',
    'Manage Roles',
    'System Settings',
    'Campaigns',
    'Audit Logs',
  ];

  static const List<String> customerPermissions = [
    'View Menu',
    'Place Order',
    'Cancel Own Order',
  ];

  static const List<String> staffPermissions = [
    'View Menu',
    'Process Orders',
    'Manage Products',
    'Manage Categories',
    'Manage Promotions',
    'View Reports',
  ];

  // Manager is NOT a predefined role.
  // It can be created manually via UC30 with custom permissions.

  static const List<String> adminPermissions = [
    'Manage Customers',
    'Manage Employees',
    'Manage Roles',
    'System Settings',
    'Campaigns',
    'Audit Logs',
    'View Reports',
  ];

  static List<String> forRole(String role) {
    switch (role) {
      case 'customer':
        return customerPermissions;
      case 'staff':
        return staffPermissions;
      case 'admin':
        return adminPermissions;
      default:
        // Custom roles (e.g. manager created via UC30) return empty
        // until UC30 dynamic RBAC is fully implemented.
        return [];
    }
  }

  /// Returns true if [permission] is granted to [role].
  static bool hasPermission(String role, String permission) {
    return forRole(role).contains(permission);
  }

  static Map<String, List<String>> get allPermissions => {
    'Customer': customerPermissions,
    'Staff': staffPermissions,
    'Admin': adminPermissions,
  };
}
