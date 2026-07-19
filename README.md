# ☕ BrewMate — Coffee Shop Management System

Hệ thống quản lý quán cà phê đầy đủ với **Flutter + SQLite**, hỗ trợ đa nền tảng (Android, iOS, Windows, macOS, Linux).

> **Version**: 1.0.0+1 | **Tests**: 186 (100% pass) | **SRS Alignment**: Core Complete + UC30 Partial

---

## 📑 Mục Lục

- [Cài Đặt & Chạy](#-cài-đặt--chạy)
- [Kiến Trúc Hệ Thống](#-kiến-trúc-hệ-thống)
- [Luồng Xác Thực & Phân Quyền](#-luồng-xác-thực--phân-quyền)
- [Cấu Trúc Dự Án](#-cấu-trúc-dự-án)
- [Database Schema](#-database-schema)
- [Các Chức Năng Chính](#-các-chức-năng-chính)
- [Testing](#-testing)
- [Device Acceptance Checklist](#-device-acceptance-checklist)
- [Bảo Mật & Best Practices](#-bảo-mật--best-practices)

---

## 🚀 Cài Đặt & Chạy

### Yêu cầu

```
Flutter SDK:   >=3.11.5
Dart SDK:      >=3.11.5
SQLite:        Tích hợp qua sqflite
```

### Cài đặt

```bash
# 1. Clone repository
git clone <repo-url>
cd coffee_shop_management_system

# 2. Cài dependencies
flutter pub get

# 3. Chạy app
flutter run

# 4. Chạy tests
flutter test

# 5. Format + Analyze + Test
dart format lib test && flutter analyze && flutter test
```

### Tài Khoản Demo (tự động seed)

| Vai Trò | Email / Code | Password |
|---------|-------------|----------|
| **Admin** | `admin@brewmate.com` | `admin123` |
| **Staff** | `staff@brewmate.com` | `staff123` |
| **Customer** | *Tạo qua màn hình Register* | *Tự chọn* |

---

## 🏗 Kiến Trúc Hệ Thống

### Pattern: Provider + Repository + Service

```
┌─────────────────────────────────────────────────┐
│  UI Layer (Screens / Widgets)                   │
│  └── watch/read Provider                       │
├─────────────────────────────────────────────────┤
│  Provider Layer (ChangeNotifier)                │
│  └── calls Domain Service                      │
├─────────────────────────────────────────────────┤
│  Domain Service Layer (Business Logic)           │
│  └── calls Repository                          │
├─────────────────────────────────────────────────┤
│  Repository Layer (Data Access)                 │
│  └── SQLite via sqflite                        │
├─────────────────────────────────────────────────┤
│  Database (SQLite)                              │
│  └── tables, indexes, transactions             │
└─────────────────────────────────────────────────┘
```

### Data Flow — Create Staff

```
StaffRegistryScreen
  → AdminStaffProvider.create(name, code, email, phone, roleName, password)
    → AdminEmployeeService.createEmployee()
      → Authorize Admin
      → Validate inputs
      → db.transaction()
        → Verify admin session (txn)
        → Lookup role by name: SELECT id FROM roles WHERE LOWER(name) = LOWER(?)
        → Check duplicate employee code/email/phone (txn)
        → Check customer email/phone collision (txn)
        → PasswordHasher.hashPassword(password, salt)
        → INSERT INTO employees (txn)
        → INSERT INTO audit_logs (txn)
      → COMMIT
    → Provider.reload()
    → Show Credentials Dialog
```

---

## 🔐 Luồng Xác Thực & Phân Quyền

### Two-Phase Login

```
Phase A — Identity Resolution (read-only, no side effects)
  └── AuthService.resolveIdentity(input)
      ├── Find in customers by email/phone
      ├── Find in employees by email/phone/code
      └── Return IdentityResult { customer, employee, hasConflict }

Phase B — Authenticate (password verify + side effects)
  ├── Customer path:  AuthService.login(input, password)
  │   └── Verify password → Save session → Return CustomerModel
  └── Employee path:  AuthService.loginEmployee(input, password)
      ├── Check isLocked / isDisabled
      ├── Verify password
      ├── Check isSupportedRole (only 'staff' | 'admin')
      ├── Save session
      └── Return EmployeeModel
```

### AuthGate Routing (Fail-Closed)

```
AuthGate
├── isLoggedIn?
│   ├── isAdmin?     → AdminNavigationHolder
│   ├── isStaff?     → StaffNavigationHolder  (exact match: role == 'staff')
│   └── isCustomer?  → CustomerHomeScreen
└── else             → LoginScreen
```

### Supported Roles

| Role | Source Table | UI Access |
|------|-------------|-----------|
| **Customer** | `customers` | Customer UI (Home, Cart, Orders, Profile) |
| **Staff** | `employees` (role_name='staff') | Staff UI (Orders, Menu, Products) |
| **Admin** | `employees` (role_name='admin') | Admin UI (Dashboard, Users, Staff Registry, Auth Matrix, Settings) |

> **Manager, Supervisor, custom roles**: NOT supported in this release. Login is **rejected** with message "This employee role is not supported." Legacy records remain visible for repair (Admin can reassign to Staff).

### Permission Matrix (Read-Only)

| Permission | Customer | Staff | Admin |
|---|---|---|---|
| View Menu | ✅ | ✅ | — |
| Place Order | ✅ | — | — |
| Cancel Own Order | ✅ | — | — |
| Process Orders | — | ✅ | — |
| Manage Products | — | ✅ | — |
| Manage Categories | — | ✅ | — |
| Manage Promotions | — | ✅ | — |
| View Reports | — | ✅ | ✅ |
| Manage Customers | — | — | ✅ |
| Manage Employees | — | — | ✅ |
| Manage Roles | — | — | ✅ |
| System Settings | — | — | ✅ |
| Campaigns | — | — | ✅ |
| Audit Logs | — | — | ✅ |

> **UC30 Status**: Partial — Dynamic role/permission management not implemented in this release.

---

## 🗄 Cấu Trúc Dự Án

```
lib/
├── app.dart                          # Root widget, routes, AuthGate
├── core/
│   ├── auth/
│   │   └── fixed_role_permissions.dart  # Permissions cứng Customer/Staff/Admin
│   ├── database/
│   │   ├── app_database.dart            # SQLite singleton
│   │   ├── database_seeder.dart         # Seed roles + demo accounts
│   │   └── database_tables.dart         # Schema migration
│   ├── errors/
│   │   └── business_exception.dart      # Exception có field name
│   ├── security/
│   │   └── password_hasher.dart         # SHA-256 + salt
│   └── session/
│       └── session_manager.dart         # SharedPreferences session
├── data/
│   ├── models/                          # 25+ data models
│   └── repositories/                    # 20+ repository classes
├── domain/
│   └── services/                        # 12 business services
├── providers/                           # 18 ChangeNotifier providers
├── screens/
│   ├── admin/      (11 screens)         # Dashboard, Users, Staff Registry, Auth Matrix, ...
│   ├── auth/       (2 screens)          # Login, Register
│   ├── customer/   (17 screens)         # Home, Cart, Checkout, Orders, Profile, ...
│   └── staff/      (12 screens)         # Orders, Menu, Categories, Products, Discounts, ...
└── services/
    └── auth_service.dart                # Identity resolution + login logic
```

---

## 🗄 Database Schema

### Core Tables

```sql
-- Roles (pre-seeded: staff, admin)
roles (id, name, description, created_at, updated_at)

-- Employees (Staff + Admin login)
employees (id, role_id, employee_code, full_name, email, phone,
           password_hash, password_salt, status, failed_login_attempts,
           locked_at, created_at, updated_at)

-- Customers (Customer login)
customers (id, full_name, email, phone, password_hash, password_salt,
           status, failed_login_attempts, locked_at, created_at, updated_at)

-- Audit Logs
audit_logs (id, employee_id, action, entity_type, entity_id, details, created_at)
```

### Security Properties

- **Password**: SHA-256(`salt:password`) — không lưu plaintext
- **Salt**: 32-byte random base64url mỗi user
- **Audit**: Mọi employee mutation được log, password không bao giờ trong audit
- **Transactions**: Mọi employee CRUD dùng `db.transaction()` + `DatabaseExecutor` parameter
- **Cross-table**: Employee và Customer là hai thực thể riêng — email/phone collision kiểm tra cả hai bảng

---

## 🧪 Testing

### Cấu Trúc Test

```
test/
├── widget_test.dart                        (1 test)   — Login screen smoke test
├── business_logic_test.dart                (145 tests) — Unit tests
│   ├── PasswordHasher, PromotionModel, CampaignModel
│   ├── FixedRolePermissions, Formatters
│   ├── Auth Identity Resolution, Auth Password Verification
│   ├── Auth Seeder, Auth State Safety
│   ├── Search, ProductImage, StatusMapping
│   ├── SearchRaceCondition, PendingImageTracker
│   ├── SearchSQL, SafeCasting, ProviderFinally
│   ├── CustomerMenu, ConcurrentDB, StaffOrderStateMachine
│   ├── OptimisticConcurrency, SchemaRepair, StaffQuerySimulation
│   ├── BusinessException, StaffCreationValidation
│   ├── StaffPasswordVerification, RoleResolutionByName
│   ├── AuthMatrixPermissions, MaintenanceStoreClosed
│   ├── LockDisableLogin, DuplicateChecks, EmployeeCodeFormat
│   ├── AuditLogSafety, FailClosedAuthRouting
│   └── StaffCreateFormErrors
├── staff_employee_integration_test.dart    (19 tests)  — SQLite integration
│   ├── Employee CRUD with hashed passwords
│   ├── Duplicate constraints (UNIQUE)
│   ├── Cross-table collision checks
│   ├── Role lookup by name
│   ├── Lock/Disable/Unlock status flow
│   ├── Legacy manager repair
│   └── Fail-closed role validation
└── admin_navigation_test.dart             (8 tests)   — UI navigation
    ├── AdminUsersScreen defaults to Customers
    ├── Staff segment selectable
    ├── Add Staff button visibility
    ├── Section switching preserves content
    └── Programmatic switchTo()
```

### Chạy Tests

```bash
# Tất cả tests
flutter test

# Test cụ thể
flutter test test/business_logic_test.dart
flutter test test/staff_employee_integration_test.dart
flutter test test/admin_navigation_test.dart

# Format + Analyze + Test
dart format lib test && flutter analyze && flutter test
```

### Kết Quả Hiện Tại

```
dart format lib test  → 152 files formatted, 0 errors
flutter analyze        → 162 issues (all info-level, 0 errors, 0 warnings)
flutter test           → 186 tests (ALL PASSED), 0 failures
```

---

## 📋 Device Acceptance Checklist

### 1. Admin Login & Navigation

- [ ] Login với `admin@brewmate.com` / `admin123`
- [ ] Bottom navigation hiển thị 5 tab: Dashboard, Users, Roles, Reports, Settings
- [ ] Dashboard hiển thị KPIs: Customers, Staff, Orders Today, Revenue Today
- [ ] Staff KPI card có arrow icon (có thể tap)

### 2. Staff Registry — Create

- [ ] Tap Users → hiển thị SegmentedButton [Customers] [Staff]
- [ ] Mặc định chọn Customers
- [ ] Chọn Staff → hiển thị danh sách employee từ SQLite
- [ ] FAB "Add Staff" hiển thị với icon person_add
- [ ] Tap "Add Staff" → mở form Create Employee
- [ ] Form có: Full Name, Employee Code, Email, Phone, Role (Staff), Password, Confirm Password
- [ ] Nhập STF002 / email mới / staff456 → Create
- [ ] Credentials dialog hiển thị: Employee Code, Email, Password, Role
- [ ] Dialog có nút Copy và Done
- [ ] STF002 xuất hiện ngay trong danh sách

### 3. Staff Registry — Error UX

- [ ] Thử tạo với email đã tồn tại (customer email) → form không đóng
- [ ] Email field viền đỏ + error message
- [ ] Error banner hiển thị "Please correct the highlighted field."
- [ ] Gõ lại email → lỗi biến mất
- [ ] Nút Create hoạt động lại

### 4. Staff Registry — Edit & Status

- [ ] Tap icon Edit → form Edit mở với dữ liệu hiện tại
- [ ] Sửa Full Name / Email / Phone → Update thành công
- [ ] Employee Code read-only khi Edit
- [ ] Lock → xác nhận lý do → status chuyển thành Locked
- [ ] Login STF002 bị chặn với message phù hợp
- [ ] Unlock → login lại được
- [ ] Disable → login bị chặn

### 5. Login STF002

- [ ] Logout Admin
- [ ] Login với STF002 / staff456
- [ ] Vào Staff UI (không phải Customer UI)
- [ ] Xem được Orders, Menu, Products

### 6. Auth Matrix

- [ ] Admin → Roles tab → Auth Matrix
- [ ] Chips: Customer, Staff, Admin
- [ ] Chọn từng role → permissions thay đổi
- [ ] Permission được phép: green check
- [ ] Permission không được phép: grey x
- [ ] Banner: "Permissions are predefined in this version..."
- [ ] Không có Switch hoặc Save button giả

### 7. Maintenance Mode

- [ ] Customer thêm sản phẩm vào Cart
- [ ] Admin → Settings → bật Maintenance Mode
- [ ] Customer → Place Order → bị chặn với message maintenance
- [ ] Cart vẫn còn nguyên
- [ ] Admin tắt Maintenance → Customer Place Order thành công

### 8. Dashboard KPI Navigation

- [ ] Admin Dashboard → tap Staff KPI card
- [ ] Mở Users tab → tự động chọn Staff section

---

## 🔒 Bảo Mật & Best Practices

### Fail-Closed Authorization

- Chỉ `staff` và `admin` được phép login. Manager, supervisor, custom roles bị từ chối.
- Session restore cũng kiểm tra `isSupportedRole` — unsupported role → clear session.
- Admin role không thể được assign từ form Create/Edit Staff.

### Password Security

- SHA-256 với salt ngẫu nhiên 32-byte cho mỗi user
- Password không bao giờ xuất hiện trong audit logs
- Plaintext password chỉ hiển thị **một lần** trong Credentials Dialog sau khi tạo
- Không hiển thị password trong bất kỳ error message nào

### Transaction Integrity

- Mọi mutation employee dùng `db.transaction()`
- Repository methods nhận `DatabaseExecutor? executor` — không gọi global `_db.db` bên trong transaction
- Duplicate checks chạy cả trong transaction để đảm bảo data integrity
- Audit log được insert trong cùng transaction

### Cross-Table Collision

- Email/phone được kiểm tra trùng trên cả `employees` và `customers`
- Customer và Employee là hai thực thể riêng biệt — không tự động chuyển đổi

---

## 📊 Log Prefixes

Hệ thống sử dụng `debugPrint` với các prefix chuẩn:

| Domain | Prefix |
|--------|--------|
| Staff Create | `[STAFF_CREATE_*]` |
| Staff Registry Load | `[STAFF_REGISTRY_*]` |
| Login | `[LOGIN_*]`, `[IDENTITY_RESOLVE]` |
| Checkout | `[PLACE_ORDER_*]`, `[CHECKOUT_*]` |
| Admin Navigation | `[ADMIN_*]` |
| Unsupported Role | `[UNSUPPORTED_EMPLOYEE_ROLE]` |
| Database Seed | `[SEED_*]` |

---

## 🛠 Tech Stack

| Layer | Technology |
|-------|-----------|
| Framework | Flutter 3.x |
| Language | Dart 3.11+ |
| Database | SQLite (sqflite) |
| State Management | Provider (ChangeNotifier) |
| Session | SharedPreferences |
| Password Hashing | SHA-256 + salt (crypto package) |
| Testing | flutter_test + sqflite_common_ffi |
| Formatting | dart format |
| Linting | flutter_lints |

---

## 📝 UC30 Status

**UC30 — Dynamic Role/Permission Management: Partial**

- ✅ Role/permission visibility (Auth Matrix read-only)
- ✅ Fixed permissions per role (Customer/Staff/Admin)
- ✅ Admin role immutable
- ❌ Dynamic create/edit roles
- ❌ Dynamic assign permissions to roles
- ❌ role_permissions table

---

*Generated with ☕ by Phison21102k4*
