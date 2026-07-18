/// Defines fixed read-only permissions per role.
/// SRS does not require dynamic RBAC; this is the single source of truth.
class FixedRolePermissions {
  FixedRolePermissions._();

  static const List<String> customerPermissions = [
    'Browse & search products',
    'View product details',
    'Add to cart',
    'Place orders',
    'Track orders',
    'Manage profile & addresses',
    'View order history',
    'Cancel pending orders',
    'Write product reviews',
    'Receive notifications',
  ];

  static const List<String> staffPermissions = [
    'View dashboard',
    'Process orders (confirm, prepare, deliver)',
    'Manage menu categories',
    'Manage products',
    'Manage promotions',
    'View revenue reports',
    'Read customer feedback',
    'Manage own profile',
  ];

  static const List<String> managerPermissions = [
    ...staffPermissions,
    'View staff performance reports',
  ];

  static const List<String> adminPermissions = [
    'View admin dashboard',
    'Manage customer accounts (lock/unlock)',
    'Manage employee accounts (CRUD)',
    'View authorization matrix',
    'Manage campaigns',
    'Configure system settings',
    'View admin reports',
    'View audit logs',
  ];

  static List<String> forRole(String role) {
    switch (role) {
      case 'customer':
        return customerPermissions;
      case 'staff':
        return staffPermissions;
      case 'manager':
        return managerPermissions;
      case 'admin':
        return adminPermissions;
      default:
        return [];
    }
  }

  static Map<String, List<String>> get allPermissions => {
    'Customer': customerPermissions,
    'Staff': staffPermissions,
    'Manager': managerPermissions,
    'Admin': adminPermissions,
  };
}
