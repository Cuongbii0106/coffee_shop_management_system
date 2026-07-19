# BrewMate — Docs vs Implementation Alignment Audit (v2)

**Date**: 2026-07-19
**Auditor**: Automated Audit (direct DOCX extraction)
**Source Documents**:
- `project_root/docs/SoftwareRequirementSpecification_for_TraditionalModel (1).docx`
- `project_root/docs/CAPSTONE PROJECT REPORT (3).docx`

---

## A. COMMAND RESULTS (Direct Execution)

```
dart format --output=none --set-exit-if-changed lib test
  → EXIT 0 — 152 files, 0 changes (clean)

flutter analyze
  → 163 issues: 1 warning (dead_code in test), 162 info (pre-existing style only)
  → 0 errors, 0 new warnings

flutter test
  → 186 tests, ALL PASSED, 0 failures

rg "Manager|Firebase|REST API|JWT|cron|TODO|mock|hardcode" lib test
  → Manager: only in SessionManager class, test comments
  → Firebase/REST API/JWT/cron: ZERO references in lib/ (only in old dead models)
  → TODO: 2 old model files referencing Spring Boot (dead code)
  → mock: 2 old repository files with Mock* classes (dead code)
```

---

## B. ACTORS — DOCS vs CODE

### SRS §2.2 (direct from DOCX)

| # | Actor | Description |
|---|-------|-------------|
| 1 | Customer | Register, browse, order, pay, track, feedback |
| 2 | Staff | Manage orders, confirm, update status, manage menu |
| 3 | Administrator | Manage system, user accounts, role permissions |
| 4 | Payment Gateway | Third-party online payment processing |

### SRS §1 (Fig 1-1) — CONFLICT

> "**Manager** uses the system to access reports and statistical information, including sales performance, revenue analysis, inventory status, and business performance indicators."

**Finding**: Manager actor appears in SRS §1 Product Overview but is **absent from SRS §2.2 actor table** (4 actors only). Code has **no Manager role** — only `staff` and `admin` in `isSupportedRole`. Manager login is rejected. This is an internal SRS contradiction.

### Code Actor Mapping

| SRS Actor | Code Support | Evidence |
|-----------|-------------|----------|
| Customer | ✅ Full | `customers` table, `AuthProvider.isCustomer`, `CustomerHomeScreen` |
| Staff | ✅ Full | `employees` table with `role_name='staff'`, `StaffNavigationHolder` |
| Administrator | ✅ Full | `employees` table with `role_name='admin'`, `AdminNavigationHolder` |
| Payment Gateway | ❌ NOT IMPLEMENTED | `PaymentService` supports COD only; no external API calls |
| Manager (SRS §1) | ❌ NOT IN CODE | `EmployeeModel.isSupportedRole` excludes manager |

---

## C. ARCHITECTURE — DOCS vs CODE (CRITICAL)

### Capstone §1.1.1 Overall System Architecture (direct quote):

> "Users, including Customer, Staff, and Admin, interact with the Flutter application. **Data is sent to the Backend via REST API/HTTPS**, processed using the MVC model, then **stored in Firebase**, and the results are returned to the application as JSON for display to the user."

### Capstone Package Diagram:

Lists: SQFlite Data Source, FirebaseUtil, NetworkUtil, REST API connections

### Code Reality:

| Docs Claim | Code Reality | Verdict |
|-------------|-------------|---------|
| REST API/HTTPS backend | Direct SQFlite (local SQLite, no HTTP calls) | **CONFLICT** |
| Firebase storage | SQLite only via `sqflite: ^2.3.0` | **CONFLICT** |
| MVC model | Provider + Repository + Service | Acceptable — different naming, same pattern |
| FirebaseUtil | Not found in lib/ | **NOT IMPLEMENTED** |
| NetworkUtil | Not found in lib/ | **NOT IMPLEMENTED** |
| JWT/Session tokens | SharedPreferences session | Acceptable — local session instead of JWT |
| Cron jobs for OTP | OTP table has `expires_at`; no cron runner | **PARTIAL** |
| Payment Gateway API | `PaymentMethod.cash` only | **NOT IMPLEMENTED** |
| Push Notification Trigger | In-app `NotificationsScreen` only | **PARTIAL** |
| Campaign Scheduling Engine | `CampaignService` with manual activate | **PARTIAL** |
| Immutable Audit Logger | `audit_logs` table with INSERT only | ✅ IMPLEMENTED |

### Capstone Database Tables:

| Capstone Table | In Code? | Notes |
|---------------|----------|-------|
| Roles | ✅ | `roles` table |
| Employees | ✅ | `employees` table |
| Customers | ✅ | `customers` table |
| Categories | ✅ | `categories` table |
| Products | ✅ | `products` table |
| Orders | ✅ | `orders` table |
| Order_Details | ✅ | `order_items` table |
| Payments | ✅ | `payments` table |
| Feedbacks | ✅ | Feedback in code |
| Promotions | ✅ | `promotions` table |
| Product_Promotions | ✅ | Junction table |
| **Inventories** | ❌ | NOT in code DB schema |
| **Inventory_Logs** | ❌ | NOT in code DB schema |
| **Schedules** | ❌ | NOT in code DB schema |
| **Attendances** | ❌ | NOT in code DB schema |

> **4 of 15 Capstone tables are NOT implemented.** BP09 (Raw Material Inventory Management) has zero code evidence.

---

## D. USE CASE TRACEABILITY (Direct from SRS DOCX)

### Legend
- ✅ IMPLEMENTED: Code, DB, UI, tests present
- ⚠️ PARTIAL: Core works, edges missing
- 🔴 CONFLICT: Code contradicts SRS requirement
- ❌ NOT IMPLEMENTED: Zero code evidence

| UC | SRS Actor | Description (from DOCX) | Status | Code Evidence | Doc-Code Gap |
|----|-----------|------------------------|--------|--------------|-------------|
| UC01 | Customer | Register Account | ✅ | `AuthService.register()` + `RegisterScreen` | Password: SRS says 8 chars, employee form uses 6 |
| UC02 | Customer | Login | ✅ | Two-phase: `resolveIdentity()` + `login()` at [auth_service.dart](lib/services/auth_service.dart) | SRS describes Customer-only login; code supports Employee login too (extension) |
| UC02A | Customer | Logout | ✅ | `AuthProvider.logout()` invalidates session | — |
| UC02B | Customer | Forgot Password (OTP) | ⚠️ | `createOtpForReset()` + `EnterOtpScreen` | SRS: "OTP valid for 5 minutes" + "Cron job scans DB". Code has `expires_at` but **no cron job** |
| UC02C | Customer | Change Password | ✅ | `ChangePasswordScreen` verifies current + new | SRS: "password must be different from current" — not enforced in code |
| UC03 | Customer | Manage Personal Info | ✅ | `ProfileScreen` + `AddressManagementScreen` | — |
| UC04 | Customer | Browse Menu | ✅ | `CustomerMenuScreen` with categories | — |
| UC04A | Customer | Manage Delivery Address | ✅ | `AddressManagementScreen` CRUD | — |
| UC05 | Customer | Search Product | ✅ | `ProductSearchScreen` with LOWER() SQL | — |
| UC05A | Customer | Cancel Order | ✅ | Only Pending Confirmation orders cancellable | — |
| UC06 | Customer | View Product Details | ✅ | `ProductDetailScreen` | — |
| UC07 | Customer | Customize Drink | ✅ | Size, sugar, ice, toppings on detail screen | — |
| UC08 | Customer | Add to Cart | ✅ | `CartService` with duplicate merging | — |
| UC09 | Customer | Manage Cart | ✅ | `CartScreen` +/-/delete | — |
| UC10 | Customer | Place Order | ✅ | `CheckoutService.placeOrder()` full transaction | SRS mentions "Pending Payment" initial state; code uses "Pending Confirmation" |
| UC11 | Customer + Gateway | Process Order Payment | 🔴 | `PaymentScreen` + `PaymentService` COD only | **SRS**: "calls Payment Gateway API to generate a payment link or QR code" + "redirects Customer to gateway" + "receives success callback". **Code**: No gateway. `PaymentMethod.cash` only. **This is a CONFLICT** |
| UC12 | Customer | Track Order Status | ✅ | `OrderTrackingScreen` with timeline | SRS: "real time" — code is poll/refresh based |
| UC13 | Customer | View Order History | ✅ | `OrderHistoryScreen` + reorder | — |
| UC14 | Customer | Apply Discount Code | ✅ | `VoucherSelectionScreen` validates expiry/min | — |
| UC15 | Customer | Review Product | ✅ | `WriteReviewScreen` 1-5 stars, completed only | — |
| UC16 | Customer | Receive Notification | ⚠️ | `NotificationsScreen` in-app | **SRS**: "push notification pop-up surfaces on the Customer's phone" + Capstone: "Automated Push Notification Trigger" + "real-time web/mobile notifications". **Code**: in-app only, no FCM, no push. **PARTIAL** |
| UC17 | Staff | View Order List | ✅ | `StaffOrdersScreen` with status filters | — |
| UC18 | Staff | Confirm Order | ✅ | `StaffOrderDetailScreen` confirm button | SRS: "sends confirmation notification" — code has no push |
| UC19 | Staff | Update Order Status | ✅ | Optimistic concurrency `WHERE id=? AND order_status=?` | SRS: "sends notification" — code has no push |
| UC20 | Staff | Manage Menu | ✅ | `StaffMenuScreen` | — |
| UC21 | Staff | Add Product | ✅ | `StaffAddProductScreen` with image picker | — |
| UC22 | Staff | Update Product | ✅ | `StaffEditProductScreen` pre-fills | — |
| UC23 | Staff | Delete Product | ✅ | Delete with confirmation dialog | — |
| UC24 | Staff | Manage Categories | ✅ | `StaffCategoriesScreen` | — |
| UC25 | Staff | Manage Availability | ✅ | Available/Unavailable toggle | — |
| UC26 | Staff | View Revenue Report | ⚠️ | `StaffReportsScreen` + `AdminDashboardScreen` KPIs | SRS: "selects a date range" + "Export Report". Code: basic stats without date range filtering |
| UC27 | Staff | Manage Discount Codes | ✅ | `StaffDiscountsScreen` full CRUD | — |
| UC28 | Staff | View Customer Feedback | ✅ | `StaffFeedbackScreen` read-only | — |
| UC29 | Admin | User Account Management | ✅ | `LockAccountScreen` lock/unlock/disable | SRS: "cannot permanently delete" — code follows this rule |
| **UC30** | Admin | **User Authorization** | 🔴 **CONFLICT** | `AuthMatrixScreen` read-only + `FixedRolePermissions` hardcoded | **SRS**: "create new role groups" + "checks or unchecks corresponding permissions (View, Add, Edit, Delete)" + "clicks Save Permission Configuration" + "immediately applies these permissions". **Code**: Read-only matrix, no create, no edit, no save, no dynamic permission resolution. **Banner says "cannot be edited here"**. **CRITICAL GAP** |
| UC31 | Admin | Manage Staff Accounts | ✅ | `StaffRegistryScreen` full CRUD + credentials dialog | SRS: "Role groups previously configured in UC30" — since UC30 is read-only, role selection is limited to Staff only |
| UC32 | Admin | Manage Promotional Campaigns | ✅ | `CampaignEngineScreen` + `CreateCampaignScreen` | SRS: "synchronizes the codes to the customer-facing interface" — campaign visibility logic in code |
| UC33 | Admin | View Consolidated Reports | ⚠️ | `ReportsScreen` + `AdminReportProvider` charts | SRS: "time filter (day, week, month, quarter, year, custom date range)" + "Export Excel/PDF". Code: basic charts, no export |
| UC34 | Admin | Manage System Configuration | ✅ | `SystemSettingsScreen` maintenance_mode, store_open, delivery_fee | SRS also mentions "toggling E-wallet payment methods" — not applicable since gateway not implemented |
| UC35 | Admin | Monitor System Activities | ✅ | `AuditLogsScreen` + INSERT-only logs | SRS: "Origin IP Address" — code doesn't track IP. SRS: "Read-only, no purge" — code follows |
| UC36 | Gateway | Process Online Payment | ❌ **NOT IMPLEMENTED** | Zero evidence of gateway integration | **SRS**: "Payment Gateway validates the request" + "Customer completes payment" + "Payment Gateway returns the result". **Capstone §3.5**: "Process Online Payment" with Class+Sequence diagrams. **Code**: No gateway. No API calls. No E-wallet. No bank card. No QR code. |

---

## E. SRS NON-SCREEN FUNCTIONS (3.1.4) vs CODE

| SRS Function | SRS Description | In Code? |
|-------------|----------------|----------|
| Token Session Invalidation Service | "background thread executing JWT/Session token revocation" | ❌ No — `SessionManager.clearSession()` is synchronous |
| OTP Expiration Checker (Cron Job) | "cyclic backend routine scanning database to invalidate expired OTPs" | ❌ No — OTP table has `expires_at` but no cron |
| Payment Gateway Integration API | "secure bidirectional external gateway bridge" | ❌ No |
| Automated Push Notification Trigger | "asynchronous event listener intercepting order state modifications" | ❌ No — no FCM/push integration |
| Campaign Scheduling & Expiring Engine | "scheduled maintenance routine executing daily database sweeps" | ❌ No — no cron/scheduler |
| Immutable Audit Log Logger | "non-blocking background logger, append-only, read-only" | ⚠️ Partial — INSERT-only but no "background" aspect |

---

## F. OLD/DEAD CODE DETECTED

| File | Issue | Recommendation |
|------|-------|---------------|
| `lib/repositories/order_repository.dart` | `MockOrderRepository` — old mock layer with REST API assumptions | DELETE |
| `lib/repositories/product_repository.dart` | `MockProductRepository` — old mock layer | DELETE |
| `lib/models/product.dart` | Old model with "TODO: Spring Boot API" | DELETE |
| `lib/models/order.dart` | Old model with "TODO: Spring Boot API" | DELETE |
| `lib/models/user_model.dart` | Old user model, superseded | DELETE |
| `lib/data/repositories/role_repository.dart` | Placeholder comment only | Either implement or document |

---

## G. FINAL DECISION

### A. CODE MUST FIX

| Priority | Issue |
|----------|-------|
| **CRITICAL** | UC30 dynamic RBAC — SRS requires create/edit/save permissions. Code is read-only. |
| **CRITICAL** | UC36 Payment Gateway — SRS requires gateway. Code has COD only. |
| **HIGH** | Architecture docs (Capstone) describe REST API + Firebase; code uses SQFlite. Must update docs. |
| **MEDIUM** | Delete dead `lib/repositories/` and `lib/models/` directories |
| **MEDIUM** | UC16 Push notifications not implemented |
| **LOW** | 4 Capstone DB tables not in schema (Inventories, Inventory_Logs, Schedules, Attendances) |
| **LOW** | Password min length: SRS=8, employee form=6 |

### B. DOCS MUST FIX

| Priority | Issue |
|----------|-------|
| **CRITICAL** | Capstone §1.1.1 describes REST API + Firebase architecture; actual is SQFlite |
| **CRITICAL** | SRS §1 mentions Manager actor; SRS §2.2 omits Manager |
| **HIGH** | SRS UC30 describes dynamic RBAC; must mark as "Phase 2" or implement |
| **HIGH** | SRS UC11, UC36 describe Payment Gateway; must document COD-only for v1 |
| **MEDIUM** | SRS §3.1.4 describes 6 non-screen functions (cron, JWT, push, gateway); none exist |
| **MEDIUM** | Capstone lists 15 DB tables; 4 are not implemented |
| **LOW** | SRS §3.2-3.3 have `<<Feature Name>>` template placeholders |
| **LOW** | Screen Authorization table (3.1.3) is incomplete |

### C. REQUIREMENT DECISIONS NEEDED

| # | Decision | Options |
|---|----------|---------|
| 1 | UC30—Dynamic RBAC | A) Implement `role_permissions` table + CRUD UI; B) Mark UC30 as Future Release, keep read-only matrix |
| 2 | UC36—Payment Gateway | A) Integrate VNPay/Momo; B) Document COD-only for current release |
| 3 | Architecture (REST vs SQFlite) | A) Migrate to REST/Firebase backend; B) Update Capstone to document SQFlite architecture |
| 4 | Manager Actor | A) Implement Manager role; B) Remove from SRS §1 Fig 1-1 |
| 5 | Push Notifications | A) Implement FCM; B) Document in-app only for current release |
| 6 | Inventory Module (BP09) | A) Implement inventory tables + UI; B) Mark as Phase 2 |

### D. UC FINAL MATRIX

| UC | Status |
|----|--------|
| UC01 | ✅ IMPLEMENTED |
| UC02 | ✅ IMPLEMENTED |
| UC02A | ✅ IMPLEMENTED |
| UC02B | ⚠️ PARTIAL (no cron, no 5-min enforcement in tests) |
| UC02C | ✅ IMPLEMENTED |
| UC03 | ✅ IMPLEMENTED |
| UC04 | ✅ IMPLEMENTED |
| UC04A | ✅ IMPLEMENTED |
| UC05 | ✅ IMPLEMENTED |
| UC05A | ✅ IMPLEMENTED |
| UC06 | ✅ IMPLEMENTED |
| UC07 | ✅ IMPLEMENTED |
| UC08 | ✅ IMPLEMENTED |
| UC09 | ✅ IMPLEMENTED |
| UC10 | ✅ IMPLEMENTED |
| UC11 | 🔴 CONFLICT (SRS: Gateway API, Code: COD only) |
| UC12 | ✅ IMPLEMENTED |
| UC13 | ✅ IMPLEMENTED |
| UC14 | ✅ IMPLEMENTED |
| UC15 | ✅ IMPLEMENTED |
| UC16 | ⚠️ PARTIAL (in-app only, no push/FCM) |
| UC17 | ✅ IMPLEMENTED |
| UC18 | ✅ IMPLEMENTED |
| UC19 | ✅ IMPLEMENTED |
| UC20 | ✅ IMPLEMENTED |
| UC21 | ✅ IMPLEMENTED |
| UC22 | ✅ IMPLEMENTED |
| UC23 | ✅ IMPLEMENTED |
| UC24 | ✅ IMPLEMENTED |
| UC25 | ✅ IMPLEMENTED |
| UC26 | ⚠️ PARTIAL (no date range filter, no export) |
| UC27 | ✅ IMPLEMENTED |
| UC28 | ✅ IMPLEMENTED |
| UC29 | ✅ IMPLEMENTED |
| UC30 | 🔴 CONFLICT (SRS: dynamic RBAC, Code: read-only matrix) |
| UC31 | ✅ IMPLEMENTED |
| UC32 | ✅ IMPLEMENTED |
| UC33 | ⚠️ PARTIAL (no date range, no export) |
| UC34 | ⚠️ PARTIAL (no payment gateway toggles) |
| UC35 | ✅ IMPLEMENTED |
| UC36 | ❌ NOT IMPLEMENTED |

**Summary**: 25 IMPLEMENTED, 6 PARTIAL, 2 CONFLICT, 1 NOT IMPLEMENTED

### E. FINAL CONCLUSION

**NOT READY — CRITICAL GAPS EXIST**

The implementation covers core customer ordering (UC01-15) and staff/admin operations (UC17-35) with 186 passing tests. However, two critical conflicts block "READY" status:

1. **UC30**: SRS explicitly requires dynamic role creation, permission check/uncheck grid, and Save button. Code implements a **read-only** permission viewer. The gap is functional — Admin cannot create roles or modify permissions.

2. **UC36**: SRS and Capstone both document Payment Gateway integration (API calls, QR codes, E-wallets, Bank cards). Code implements **Cash on Delivery only**. The Payment Gateway is listed as a primary actor in SRS §2.2.

3. **Architecture Documentation**: Capstone describes REST API + Firebase backend with MVC. Actual implementation is **direct SQFlite** with Provider pattern. This is a documentation mismatch, not a functional gap — but it means the Capstone report does not describe the actual system.

4. **4 Capstone DB tables missing**: Inventories, Inventory_Logs, Schedules, Attendances — BP09 (Inventory Management) has zero code.

**Recommendation**: Update SRS/Capstone to match actual SQFlite + Provider architecture for v1.0. Mark UC30 (dynamic RBAC), UC36 (payment gateway), BP09 (inventory), and push notifications as Phase 2 / Future Release. Then re-audit for READY status.

---

*Audit completed 2026-07-19 — Evidence sourced directly from DOCX extraction + code analysis*
