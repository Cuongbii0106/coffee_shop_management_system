/// Raw CREATE TABLE statements for brewmate.db (version 1).
///
/// Money is stored as INTEGER (VND).
/// Booleans are stored as INTEGER (0/1).
/// Dates are ISO-8601 UTC strings.
class DatabaseTables {
  DatabaseTables._();

  // ── 1. customers ───────────────────────────────────────────────────────

  static const String createCustomers = '''
    CREATE TABLE customers (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      full_name TEXT NOT NULL,
      phone TEXT NOT NULL UNIQUE,
      email TEXT NOT NULL UNIQUE,
      password_hash TEXT NOT NULL,
      password_salt TEXT NOT NULL,
      avatar_path TEXT,
      loyalty_points INTEGER NOT NULL DEFAULT 0,
      status TEXT NOT NULL DEFAULT 'active',
      failed_login_attempts INTEGER NOT NULL DEFAULT 0,
      locked_at TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
  ''';

  // ── 2. customer_addresses ──────────────────────────────────────────────

  static const String createCustomerAddresses = '''
    CREATE TABLE customer_addresses (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      customer_id INTEGER NOT NULL,
      recipient_name TEXT NOT NULL,
      phone TEXT NOT NULL,
      address_line TEXT NOT NULL,
      delivery_note TEXT,
      is_default INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (customer_id) REFERENCES customers(id) ON DELETE CASCADE
    )
  ''';

  // ── 3. otp_requests ────────────────────────────────────────────────────

  static const String createOtpRequests = '''
    CREATE TABLE otp_requests (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      customer_id INTEGER NOT NULL,
      destination TEXT NOT NULL,
      otp_hash TEXT NOT NULL,
      purpose TEXT NOT NULL,
      expires_at TEXT NOT NULL,
      verified_at TEXT,
      attempts INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL,
      FOREIGN KEY (customer_id) REFERENCES customers(id) ON DELETE CASCADE
    )
  ''';

  // ── 4. categories ──────────────────────────────────────────────────────

  static const String createCategories = '''
    CREATE TABLE categories (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL UNIQUE,
      image_path TEXT,
      status TEXT NOT NULL DEFAULT 'visible',
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
  ''';

  // ── 5. products ────────────────────────────────────────────────────────

  static const String createProducts = '''
    CREATE TABLE products (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      category_id INTEGER NOT NULL,
      name TEXT NOT NULL,
      description TEXT,
      image_path TEXT,
      base_price INTEGER NOT NULL,
      promotional_price INTEGER,
      is_best_seller INTEGER NOT NULL DEFAULT 0,
      is_featured INTEGER NOT NULL DEFAULT 0,
      availability_status TEXT NOT NULL DEFAULT 'in_stock',
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (category_id) REFERENCES categories(id)
    )
  ''';

  // ── 6. product_sizes ───────────────────────────────────────────────────

  static const String createProductSizes = '''
    CREATE TABLE product_sizes (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      product_id INTEGER NOT NULL,
      name TEXT NOT NULL,
      extra_price INTEGER NOT NULL DEFAULT 0,
      FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE
    )
  ''';

  // ── 7. toppings ────────────────────────────────────────────────────────

  static const String createToppings = '''
    CREATE TABLE toppings (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL UNIQUE,
      price INTEGER NOT NULL,
      is_available INTEGER NOT NULL DEFAULT 1
    )
  ''';

  // ── 8. product_toppings ────────────────────────────────────────────────

  static const String createProductToppings = '''
    CREATE TABLE product_toppings (
      product_id INTEGER NOT NULL,
      topping_id INTEGER NOT NULL,
      PRIMARY KEY (product_id, topping_id),
      FOREIGN KEY (product_id) REFERENCES products(id) ON DELETE CASCADE,
      FOREIGN KEY (topping_id) REFERENCES toppings(id) ON DELETE CASCADE
    )
  ''';

  // ── 9. carts ───────────────────────────────────────────────────────────

  static const String createCarts = '''
    CREATE TABLE carts (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      customer_id INTEGER NOT NULL UNIQUE,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (customer_id) REFERENCES customers(id) ON DELETE CASCADE
    )
  ''';

  // ── 10. cart_items ─────────────────────────────────────────────────────

  static const String createCartItems = '''
    CREATE TABLE cart_items (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      cart_id INTEGER NOT NULL,
      product_id INTEGER NOT NULL,
      size_name TEXT NOT NULL,
      size_extra_price INTEGER NOT NULL DEFAULT 0,
      sugar_level TEXT NOT NULL,
      ice_level TEXT NOT NULL,
      quantity INTEGER NOT NULL,
      unit_price INTEGER NOT NULL,
      note TEXT,
      customization_key TEXT NOT NULL,
      FOREIGN KEY (cart_id) REFERENCES carts(id) ON DELETE CASCADE,
      FOREIGN KEY (product_id) REFERENCES products(id)
    )
  ''';

  // ── 11. cart_item_toppings ─────────────────────────────────────────────

  static const String createCartItemToppings = '''
    CREATE TABLE cart_item_toppings (
      cart_item_id INTEGER NOT NULL,
      topping_id INTEGER NOT NULL,
      topping_name TEXT NOT NULL,
      topping_price INTEGER NOT NULL,
      PRIMARY KEY (cart_item_id, topping_id),
      FOREIGN KEY (cart_item_id) REFERENCES cart_items(id) ON DELETE CASCADE
    )
  ''';

  // ── 12. promotions ─────────────────────────────────────────────────────

  static const String createPromotions = '''
    CREATE TABLE promotions (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      code TEXT NOT NULL UNIQUE,
      title TEXT NOT NULL,
      description TEXT,
      discount_type TEXT NOT NULL,
      discount_value INTEGER NOT NULL,
      min_order_value INTEGER NOT NULL DEFAULT 0,
      max_discount INTEGER,
      start_at TEXT NOT NULL,
      end_at TEXT NOT NULL,
      usage_limit INTEGER,
      used_count INTEGER NOT NULL DEFAULT 0,
      status TEXT NOT NULL DEFAULT 'active'
    )
  ''';

  // ── 13. orders ─────────────────────────────────────────────────────────

  static const String createOrders = '''
    CREATE TABLE orders (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      order_code TEXT NOT NULL UNIQUE,
      customer_id INTEGER NOT NULL,
      address_id INTEGER,
      recipient_name TEXT NOT NULL,
      recipient_phone TEXT NOT NULL,
      delivery_address TEXT NOT NULL,
      delivery_note TEXT,
      subtotal INTEGER NOT NULL,
      discount_amount INTEGER NOT NULL DEFAULT 0,
      delivery_fee INTEGER NOT NULL DEFAULT 0,
      total_amount INTEGER NOT NULL,
      promotion_id INTEGER,
      voucher_code TEXT,
      payment_method TEXT NOT NULL,
      payment_status TEXT NOT NULL,
      order_status TEXT NOT NULL,
      cancel_reason TEXT,
      estimated_at TEXT,
      created_at TEXT NOT NULL,
      confirmed_at TEXT,
      preparing_at TEXT,
      ready_at TEXT,
      delivering_at TEXT,
      completed_at TEXT,
      cancelled_at TEXT,
      processed_by_employee_id INTEGER REFERENCES employees(id) ON DELETE SET NULL,
      updated_at TEXT,
      FOREIGN KEY (customer_id) REFERENCES customers(id),
      FOREIGN KEY (address_id) REFERENCES customer_addresses(id),
      FOREIGN KEY (promotion_id) REFERENCES promotions(id)
    )
  ''';

  // ── 14. order_items ────────────────────────────────────────────────────

  static const String createOrderItems = '''
    CREATE TABLE order_items (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      order_id INTEGER NOT NULL,
      product_id INTEGER,
      product_name TEXT NOT NULL,
      product_image_path TEXT,
      size_name TEXT NOT NULL,
      sugar_level TEXT NOT NULL,
      ice_level TEXT NOT NULL,
      quantity INTEGER NOT NULL,
      base_unit_price INTEGER NOT NULL,
      topping_total INTEGER NOT NULL DEFAULT 0,
      final_unit_price INTEGER NOT NULL,
      note TEXT,
      FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE CASCADE
    )
  ''';

  // ── 15. order_item_toppings ────────────────────────────────────────────

  static const String createOrderItemToppings = '''
    CREATE TABLE order_item_toppings (
      order_item_id INTEGER NOT NULL,
      topping_name TEXT NOT NULL,
      topping_price INTEGER NOT NULL,
      FOREIGN KEY (order_item_id) REFERENCES order_items(id) ON DELETE CASCADE
    )
  ''';

  // ── 16. payments ───────────────────────────────────────────────────────

  static const String createPayments = '''
    CREATE TABLE payments (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      order_id INTEGER NOT NULL UNIQUE,
      method TEXT NOT NULL,
      amount INTEGER NOT NULL,
      status TEXT NOT NULL,
      transaction_code TEXT,
      paid_at TEXT,
      created_at TEXT NOT NULL,
      FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE CASCADE
    )
  ''';

  // ── 17. feedbacks ──────────────────────────────────────────────────────

  static const String createFeedbacks = '''
    CREATE TABLE feedbacks (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      customer_id INTEGER NOT NULL,
      order_id INTEGER NOT NULL,
      product_id INTEGER,
      rating INTEGER NOT NULL CHECK(rating BETWEEN 1 AND 5),
      comment TEXT,
      image_path TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      UNIQUE(customer_id, order_id, product_id),
      FOREIGN KEY (customer_id) REFERENCES customers(id),
      FOREIGN KEY (order_id) REFERENCES orders(id),
      FOREIGN KEY (product_id) REFERENCES products(id)
    )
  ''';

  // ── 18. recent_searches ────────────────────────────────────────────────

  static const String createRecentSearches = '''
    CREATE TABLE recent_searches (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      customer_id INTEGER,
      keyword TEXT NOT NULL,
      searched_at TEXT NOT NULL,
      FOREIGN KEY (customer_id) REFERENCES customers(id) ON DELETE CASCADE
    )
  ''';

  // ── 19. roles ───────────────────────────────────────────────────────────

  static const String createRoles = '''
    CREATE TABLE roles (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL UNIQUE COLLATE NOCASE,
      description TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
  ''';

  // ── 20. employees ──────────────────────────────────────────────────────

  static const String createEmployees = '''
    CREATE TABLE employees (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      role_id INTEGER NOT NULL,
      employee_code TEXT NOT NULL UNIQUE COLLATE NOCASE,
      full_name TEXT NOT NULL,
      email TEXT NOT NULL UNIQUE COLLATE NOCASE,
      phone TEXT NOT NULL UNIQUE,
      password_hash TEXT NOT NULL,
      password_salt TEXT NOT NULL,
      avatar_path TEXT,
      status TEXT NOT NULL DEFAULT 'active',
      failed_login_attempts INTEGER NOT NULL DEFAULT 0,
      locked_at TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (role_id) REFERENCES roles(id)
    )
  ''';

  // ── 21. notifications ──────────────────────────────────────────────────

  static const String createNotifications = '''
    CREATE TABLE notifications (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      customer_id INTEGER NOT NULL,
      order_id INTEGER,
      title TEXT NOT NULL,
      message TEXT NOT NULL,
      type TEXT NOT NULL,
      is_read INTEGER NOT NULL DEFAULT 0 CHECK(is_read IN (0,1)),
      created_at TEXT NOT NULL,
      FOREIGN KEY (customer_id) REFERENCES customers(id) ON DELETE CASCADE,
      FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE SET NULL
    )
  ''';

  // ── 22. order_status_history ────────────────────────────────────────────

  static const String createOrderStatusHistory = '''
    CREATE TABLE order_status_history (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      order_id INTEGER NOT NULL,
      from_status TEXT,
      to_status TEXT NOT NULL,
      employee_id INTEGER,
      note TEXT,
      created_at TEXT NOT NULL,
      FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE CASCADE,
      FOREIGN KEY (employee_id) REFERENCES employees(id) ON DELETE SET NULL
    )
  ''';

  // ── Migration helpers ──────────────────────────────────────────────────

  static const String alterOrdersAddProcessedBy = '''
    ALTER TABLE orders ADD COLUMN processed_by_employee_id INTEGER REFERENCES employees(id) ON DELETE SET NULL
  ''';

  static const String alterOrdersAddUpdatedAt = '''
    ALTER TABLE orders ADD COLUMN updated_at TEXT
  ''';

  // ── 23. audit_logs ──────────────────────────────────────────────────────

  static const String createAuditLogs = '''
    CREATE TABLE audit_logs (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      employee_id INTEGER,
      action TEXT NOT NULL,
      entity_type TEXT NOT NULL,
      entity_id INTEGER,
      details TEXT,
      created_at TEXT NOT NULL,
      FOREIGN KEY (employee_id) REFERENCES employees(id) ON DELETE SET NULL
    )
  ''';

  // ── Indexes for product/category ───────────────────────────────────────

  static const List<String> menuIndexes = [
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_categories_name_nocase ON categories(name COLLATE NOCASE)',
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_product_sizes_product_name ON product_sizes(product_id, name COLLATE NOCASE)',
    'CREATE INDEX IF NOT EXISTS idx_products_category_name ON products(category_id, name)',
    'CREATE INDEX IF NOT EXISTS idx_products_category_avail ON products(category_id, availability_status)',
    'CREATE INDEX IF NOT EXISTS idx_products_featured_avail ON products(is_featured, availability_status)',
    'CREATE INDEX IF NOT EXISTS idx_products_bestseller_avail ON products(is_best_seller, availability_status)',
    'CREATE INDEX IF NOT EXISTS idx_product_toppings_product ON product_toppings(product_id)',
    'CREATE INDEX IF NOT EXISTS idx_product_toppings_topping ON product_toppings(topping_id)',
    'CREATE INDEX IF NOT EXISTS idx_categories_status ON categories(status)',
    'CREATE INDEX IF NOT EXISTS idx_audit_logs_created ON audit_logs(created_at)',
    'CREATE INDEX IF NOT EXISTS idx_audit_logs_employee ON audit_logs(employee_id, created_at)',
    'CREATE INDEX IF NOT EXISTS idx_audit_logs_entity ON audit_logs(entity_type, entity_id)',
  ];

  // ── 24. system_settings ────────────────────────────────────────────────

  static const String createSystemSettings = '''
    CREATE TABLE system_settings (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      setting_key TEXT NOT NULL UNIQUE,
      setting_value TEXT NOT NULL,
      value_type TEXT NOT NULL CHECK(value_type IN ('integer','boolean','text','decimal')),
      description TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      updated_by_employee_id INTEGER,
      FOREIGN KEY (updated_by_employee_id) REFERENCES employees(id) ON DELETE SET NULL
    )
  ''';

  // ── 25. campaigns ──────────────────────────────────────────────────────

  static const String createCampaigns = '''
    CREATE TABLE campaigns (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      title TEXT NOT NULL,
      message TEXT NOT NULL,
      channel TEXT NOT NULL CHECK(channel IN ('in_app','email','sms')),
      audience TEXT NOT NULL CHECK(audience IN ('all_customers','active_customers')),
      status TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','scheduled','sent','cancelled')),
      scheduled_at TEXT,
      sent_at TEXT,
      cancelled_at TEXT,
      created_by_employee_id INTEGER NOT NULL,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (created_by_employee_id) REFERENCES employees(id) ON DELETE RESTRICT
    )
  ''';

  // ── 26. campaign_recipients ────────────────────────────────────────────

  static const String createCampaignRecipients = '''
    CREATE TABLE campaign_recipients (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      campaign_id INTEGER NOT NULL,
      customer_id INTEGER NOT NULL,
      notification_id INTEGER,
      delivery_status TEXT NOT NULL DEFAULT 'pending' CHECK(delivery_status IN ('pending','delivered','failed','skipped')),
      delivered_at TEXT,
      error_message TEXT,
      created_at TEXT NOT NULL,
      FOREIGN KEY (campaign_id) REFERENCES campaigns(id) ON DELETE CASCADE,
      FOREIGN KEY (customer_id) REFERENCES customers(id) ON DELETE CASCADE,
      FOREIGN KEY (notification_id) REFERENCES notifications(id) ON DELETE SET NULL,
      UNIQUE(campaign_id, customer_id)
    )
  ''';

  // ── Campaign indexes ───────────────────────────────────────────────────

  static const List<String> campaignIndexes = [
    'CREATE INDEX IF NOT EXISTS idx_campaigns_status_scheduled ON campaigns(status, scheduled_at)',
    'CREATE INDEX IF NOT EXISTS idx_campaigns_creator ON campaigns(created_by_employee_id, created_at)',
    'CREATE INDEX IF NOT EXISTS idx_campaign_recipients_campaign ON campaign_recipients(campaign_id, delivery_status)',
    'CREATE INDEX IF NOT EXISTS idx_campaign_recipients_customer ON campaign_recipients(customer_id)',
  ];

  // ── All tables in creation order ───────────────────────────────────────

  static const List<String> allTables = [
    createCustomers,
    createCustomerAddresses,
    createOtpRequests,
    createCategories,
    createProducts,
    createProductSizes,
    createToppings,
    createProductToppings,
    createCarts,
    createCartItems,
    createCartItemToppings,
    createPromotions,
    createOrders,
    createOrderItems,
    createOrderItemToppings,
    createPayments,
    createFeedbacks,
    createRecentSearches,
    createRoles,
    createEmployees,
    createNotifications,
    createOrderStatusHistory,
    createAuditLogs,
    createSystemSettings,
    createCampaigns,
    createCampaignRecipients,
  ];
}
