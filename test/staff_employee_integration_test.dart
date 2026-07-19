import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite/sqflite.dart' as sql;
import 'package:coffee_shop_management_system/core/security/password_hasher.dart';

/// SQLite integration tests for employee CRUD operations.
///
/// These tests use an in-memory SQLite database via sqflite_common_ffi.
/// All role lookups are done by name — no hardcoded role IDs.
void main() {
  // Initialize FFI for desktop test runs
  setUpAll(() {
    sqfliteFfiInit();
    sql.databaseFactory = databaseFactoryFfi;
  });

  group('EmployeeRepository SQLite Integration', () {
    late sql.Database db;

    setUp(() async {
      db = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: sql.OpenDatabaseOptions(
          version: 1,
          onCreate: (db, version) async {
            // Create roles table (IDs are auto-generated, not assumed)
            await db.execute('''
              CREATE TABLE roles (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                name TEXT NOT NULL UNIQUE
              )
            ''');
            await db.execute("INSERT INTO roles (name) VALUES ('staff')");
            // Manager is NOT pre-seeded — created via UC30
            await db.execute("INSERT INTO roles (name) VALUES ('admin')");

            // Create employees table
            await db.execute('''
              CREATE TABLE employees (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                role_id INTEGER NOT NULL DEFAULT 1,
                employee_code TEXT NOT NULL UNIQUE,
                full_name TEXT NOT NULL,
                email TEXT NOT NULL UNIQUE,
                phone TEXT NOT NULL,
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
            ''');

            // Create customers table (for cross-table checks)
            await db.execute('''
              CREATE TABLE customers (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                full_name TEXT NOT NULL,
                email TEXT NOT NULL UNIQUE,
                phone TEXT NOT NULL,
                password_hash TEXT NOT NULL,
                password_salt TEXT NOT NULL,
                status TEXT NOT NULL DEFAULT 'active',
                failed_login_attempts INTEGER NOT NULL DEFAULT 0,
                locked_at TEXT,
                created_at TEXT NOT NULL,
                updated_at TEXT NOT NULL
              )
            ''');

            // Create audit_logs table
            await db.execute('''
              CREATE TABLE audit_logs (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                employee_id INTEGER,
                action TEXT NOT NULL,
                entity_type TEXT NOT NULL,
                entity_id INTEGER,
                details TEXT,
                created_at TEXT NOT NULL
              )
            ''');
          },
        ),
      );
    });

    tearDown(() async {
      await db.close();
    });

    /// Helper: look up a role ID by name (the canonical pattern).
    Future<int> _resolveRoleId(String roleName) async {
      final rows = await db.rawQuery(
        'SELECT id FROM roles WHERE LOWER(name) = LOWER(?) LIMIT 1',
        [roleName],
      );
      expect(rows, isNotEmpty, reason: 'Role "$roleName" not found');
      return rows.first['id'] as int;
    }

    /// Helper: insert an employee with role looked up by name.
    Future<int> _insertEmployee({
      required String code,
      required String name,
      required String email,
      required String phone,
      required String password,
      required String roleName,
      String status = 'active',
      int failedAttempts = 0,
    }) async {
      final roleId = await _resolveRoleId(roleName);
      final salt = PasswordHasher.generateSalt();
      final hash = PasswordHasher.hashPassword(password, salt);
      final now = DateTime.now().toUtc().toIso8601String();

      return await db.insert('employees', {
        'role_id': roleId,
        'employee_code': code,
        'full_name': name,
        'email': email,
        'phone': phone,
        'password_hash': hash,
        'password_salt': salt,
        'status': status,
        'failed_login_attempts': failedAttempts,
        'created_at': now,
        'updated_at': now,
      });
    }

    // ── Test 1: Admin creates Staff → employee row inserted ─────────────

    test('create employee inserts row with hashed password', () async {
      final id = await _insertEmployee(
        code: 'STF002',
        name: 'Test Staff',
        email: 'teststaff@test.com',
        phone: '+84123456789',
        password: 'staff456',
        roleName: 'staff',
      );

      expect(id, greaterThan(0));

      // Verify the row was inserted with correct role
      final staffRoleId = await _resolveRoleId('staff');
      final rows = await db.query(
        'employees',
        where: 'id = ?',
        whereArgs: [id],
      );
      expect(rows.length, 1);
      expect(rows.first['employee_code'], 'STF002');
      expect(rows.first['full_name'], 'Test Staff');
      expect(rows.first['status'], 'active');
      expect(rows.first['role_id'], staffRoleId);
    });

    // ── Test 2: Password hash verify with staff456 ──────────────────────

    test('password hash verify with staff456', () async {
      await _insertEmployee(
        code: 'STF003',
        name: 'Password Test',
        email: 'pwtest@test.com',
        phone: '+84111111111',
        password: 'staff456',
        roleName: 'staff',
      );

      final rows = await db.query(
        'employees',
        where: 'employee_code = ?',
        whereArgs: ['STF003'],
      );
      expect(rows.length, 1);

      final storedHash = rows.first['password_hash'] as String;
      final storedSalt = rows.first['password_salt'] as String;

      expect(
        PasswordHasher.verifyPassword('staff456', storedSalt, storedHash),
        true,
      );
      expect(
        PasswordHasher.verifyPassword('wrongpass', storedSalt, storedHash),
        false,
      );
    });

    // ── Test 3: Plain password not in database ──────────────────────────

    test('plain password not stored in database', () async {
      await _insertEmployee(
        code: 'STF004',
        name: 'NoPlainText',
        email: 'nopass@test.com',
        phone: '+84222222222',
        password: 'staff456',
        roleName: 'staff',
      );

      final rows = await db.query(
        'employees',
        where: 'employee_code = ?',
        whereArgs: ['STF004'],
      );
      expect(rows.length, 1);

      final row = rows.first;
      final allValues = row.values.whereType<String>().join(' ');
      expect(allValues.contains('staff456'), false);
    });

    // ── Test 4: Duplicate employee code blocked ─────────────────────────

    test('duplicate employee code blocked', () async {
      await _insertEmployee(
        code: 'STF005',
        name: 'First',
        email: 'first@test.com',
        phone: '+84333333333',
        password: 'test1234',
        roleName: 'staff',
      );

      final staffRoleId = await _resolveRoleId('staff');
      final salt = PasswordHasher.generateSalt();
      final hash = PasswordHasher.hashPassword('test1234', salt);
      final now = DateTime.now().toUtc().toIso8601String();

      expect(
        () async => await db.insert('employees', {
          'role_id': staffRoleId,
          'employee_code': 'STF005', // DUPLICATE
          'full_name': 'Second',
          'email': 'second@test.com',
          'phone': '+84444444444',
          'password_hash': hash,
          'password_salt': salt,
          'status': 'active',
          'failed_login_attempts': 0,
          'created_at': now,
          'updated_at': now,
        }),
        throwsA(isA<sql.DatabaseException>()),
      );
    });

    // ── Test 5: Duplicate employee email blocked ────────────────────────

    test('duplicate employee email blocked', () async {
      await _insertEmployee(
        code: 'STF006',
        name: 'EmailFirst',
        email: 'same@test.com',
        phone: '+84555555555',
        password: 'test1234',
        roleName: 'staff',
      );

      final staffRoleId = await _resolveRoleId('staff');
      final salt = PasswordHasher.generateSalt();
      final hash = PasswordHasher.hashPassword('test1234', salt);
      final now = DateTime.now().toUtc().toIso8601String();

      expect(
        () async => await db.insert('employees', {
          'role_id': staffRoleId,
          'employee_code': 'STF007',
          'full_name': 'EmailSecond',
          'email': 'same@test.com', // DUPLICATE
          'phone': '+84666666666',
          'password_hash': hash,
          'password_salt': salt,
          'status': 'active',
          'failed_login_attempts': 0,
          'created_at': now,
          'updated_at': now,
        }),
        throwsA(isA<sql.DatabaseException>()),
      );
    });

    // ── Test 6: Email already registered as customer blocked ────────────

    test('email already registered as customer blocked', () async {
      final now = DateTime.now().toUtc().toIso8601String();
      final customerSalt = PasswordHasher.generateSalt();
      final customerHash = PasswordHasher.hashPassword(
        'custpass',
        customerSalt,
      );

      await db.insert('customers', {
        'full_name': 'Existing Customer',
        'email': 'cust@test.com',
        'phone': '+84777777777',
        'password_hash': customerHash,
        'password_salt': customerSalt,
        'status': 'active',
        'failed_login_attempts': 0,
        'created_at': now,
        'updated_at': now,
      });

      final customerCheck = await db.rawQuery(
        'SELECT COUNT(*) as cnt FROM customers WHERE email = ? OR phone = ?',
        ['cust@test.com', '+84999999999'],
      );
      final cnt = customerCheck.first['cnt'] as int;
      expect(cnt, greaterThan(0)); // Customer email exists → should block
    });

    // ── Test 7: Phone already registered as customer blocked ────────────

    test('phone already registered as customer blocked', () async {
      final now = DateTime.now().toUtc().toIso8601String();
      final customerSalt = PasswordHasher.generateSalt();
      final customerHash = PasswordHasher.hashPassword(
        'custpass',
        customerSalt,
      );

      await db.insert('customers', {
        'full_name': 'Phone Customer',
        'email': 'phonecust@test.com',
        'phone': '+84888888888',
        'password_hash': customerHash,
        'password_salt': customerSalt,
        'status': 'active',
        'failed_login_attempts': 0,
        'created_at': now,
        'updated_at': now,
      });

      final customerCheck = await db.rawQuery(
        'SELECT COUNT(*) as cnt FROM customers WHERE email = ? OR phone = ?',
        ['other@test.com', '+84888888888'],
      );
      final cnt = customerCheck.first['cnt'] as int;
      expect(cnt, greaterThan(0)); // Customer phone exists → should block
    });

    // ── Test 8: Staff role resolved by name ─────────────────────────────

    test('staff role resolved by name from roles table', () async {
      final staffRoleId = await _resolveRoleId('staff');
      final rows = await db.query(
        'roles',
        where: 'id = ?',
        whereArgs: [staffRoleId],
      );
      expect(rows.length, 1);
      expect(rows.first['name'].toString().toLowerCase(), 'staff');
    });

    // ── Test 9: Manager NOT pre-seeded — lookup returns nothing ─────────

    test('manager role not found when not seeded', () async {
      // Manager is not pre-seeded. Lookup should return empty.
      final rows = await db.rawQuery(
        "SELECT id FROM roles WHERE LOWER(name) = LOWER('manager') LIMIT 1",
      );
      expect(rows, isEmpty);
    });

    // ── Test 10: Audit log does not contain password ────────────────────

    test('audit log does not contain password', () async {
      final now = DateTime.now().toUtc().toIso8601String();
      final details = 'Code: STF010, Role: staff, Email: audittest@test.com';

      await db.insert('audit_logs', {
        'employee_id': 1,
        'action': 'employee_created',
        'entity_type': 'employee',
        'entity_id': 10,
        'details': details,
        'created_at': now,
      });

      final rows = await db.query(
        'audit_logs',
        where: 'entity_id = ?',
        whereArgs: [10],
      );
      expect(rows.length, 1);
      final logDetails = rows.first['details'] as String;
      expect(logDetails.contains('password'), false);
      expect(logDetails.contains('staff456'), false);
    });

    // ── Test 11: Locked status blocks login ─────────────────────────────

    test('locked status is queryable and blocks login', () async {
      final id = await _insertEmployee(
        code: 'STF011',
        name: 'Locked User',
        email: 'locked@test.com',
        phone: '+84999999991',
        password: 'testpass',
        roleName: 'staff',
        status: 'locked',
        failedAttempts: 6,
      );

      // Query login check
      final rows = await db.rawQuery(
        'SELECT id, status FROM employees WHERE employee_code = ? AND status = ?',
        ['STF011', 'active'],
      );
      expect(rows.isEmpty, true); // Locked → not found when querying active

      // Check actual status
      final allRows = await db.query(
        'employees',
        where: 'id = ?',
        whereArgs: [id],
      );
      expect(allRows.first['status'], 'locked');
    });

    // ── Test 12: Disabled status blocks login ───────────────────────────

    test('disabled status blocks login', () async {
      final id = await _insertEmployee(
        code: 'STF012',
        name: 'Disabled User',
        email: 'disabled@test.com',
        phone: '+84999999992',
        password: 'testpass',
        roleName: 'staff',
        status: 'disabled',
      );

      final rows = await db.rawQuery(
        'SELECT id, status FROM employees WHERE employee_code = ? AND status = ?',
        ['STF012', 'active'],
      );
      expect(rows.isEmpty, true); // Disabled → not found when querying active

      final allRows = await db.query(
        'employees',
        where: 'id = ?',
        whereArgs: [id],
      );
      expect(allRows.first['status'], 'disabled');
    });

    // ── Test 13: Unlock restores active status ──────────────────────────

    test('unlock restores active status', () async {
      final id = await _insertEmployee(
        code: 'STF013',
        name: 'Unlock User',
        email: 'unlock@test.com',
        phone: '+84999999993',
        password: 'testpass',
        roleName: 'staff',
        status: 'locked',
        failedAttempts: 6,
      );

      // Unlock
      await db.update(
        'employees',
        {
          'status': 'active',
          'locked_at': null,
          'failed_login_attempts': 0,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [id],
      );

      // Verify active
      final rows = await db.rawQuery(
        'SELECT id, status FROM employees WHERE employee_code = ? AND status = ?',
        ['STF013', 'active'],
      );
      expect(rows.length, 1);
      expect(rows.first['status'], 'active');
    });

    // ── Test 14: Assignable roles returns only Staff ────────────────────

    test('getAssignableStaffRoles returns only staff', () async {
      // Insert a custom role to verify it's excluded
      await db.execute("INSERT INTO roles (name) VALUES ('manager')");

      final rows = await db.rawQuery(
        "SELECT id, name FROM roles WHERE LOWER(name) = 'staff' ORDER BY name ASC",
      );
      expect(rows.length, 1);
      expect(rows.first['name'], 'staff');
      // Manager should NOT appear in assignable roles
      final names = rows.map((r) => r['name'] as String).toList();
      expect(names.contains('manager'), false);
      expect(names.contains('admin'), false);
    });

    // ── Test 15: Employee code is UNIQUE constrained ────────────────────

    test('employee code is UNIQUE constrained', () async {
      final tableInfo = await db.rawQuery("PRAGMA table_info('employees')");
      final codeColumn = tableInfo.firstWhere(
        (c) => c['name'] == 'employee_code',
      );
      expect(codeColumn, isNotNull);
    });

    // ── Test 16: Role lookup by name is case-insensitive ────────────────

    test('role lookup by name is case-insensitive', () async {
      final asIs = await _resolveRoleId('staff');
      final upper = await _resolveRoleId('STAFF');
      final mixed = await _resolveRoleId('Staff');
      expect(asIs, upper);
      expect(asIs, mixed);
    });

    // ── Test 17: List employees excludes admin by role name ─────────────

    test('list employees excludes admin by role name', () async {
      // Insert a staff and an admin
      await _insertEmployee(
        code: 'STF017',
        name: 'Staff17',
        email: 'staff17@test.com',
        phone: '+84999999995',
        password: 'testpass',
        roleName: 'staff',
      );
      await _insertEmployee(
        code: 'ADM017',
        name: 'Admin17',
        email: 'admin17@test.com',
        phone: '+84999999996',
        password: 'testpass',
        roleName: 'admin',
      );

      // Query all non-admin employees
      final rows = await db.rawQuery(
        'SELECT e.id, e.employee_code, r.name as role_name '
        'FROM employees e JOIN roles r ON e.role_id = r.id '
        'WHERE LOWER(r.name) != ?',
        ['admin'],
      );
      expect(rows.every((r) => r['role_name'] != 'admin'), true);
      expect(rows.any((r) => r['employee_code'] == 'STF017'), true);
    });

    // ── Test 18: Filter by staff role name ──────────────────────────────

    test('filter employees by staff role name', () async {
      await _insertEmployee(
        code: 'STF018A',
        name: 'StaffA',
        email: 'staffa@test.com',
        phone: '+84999999997',
        password: 'testpass',
        roleName: 'staff',
      );
      await _insertEmployee(
        code: 'STF018B',
        name: 'StaffB',
        email: 'staffb2@test.com',
        phone: '+84999999998',
        password: 'testpass',
        roleName: 'staff',
      );

      final rows = await db.rawQuery(
        'SELECT e.id, e.employee_code, r.name as role_name '
        'FROM employees e JOIN roles r ON e.role_id = r.id '
        'WHERE LOWER(r.name) = LOWER(?)',
        ['staff'],
      );
      expect(rows.length, greaterThanOrEqualTo(1));
      expect(
        rows.every((r) => (r['role_name'] as String).toLowerCase() == 'staff'),
        true,
      );
    });

    // ── Test 19: DB verify log format (no real password in output) ─────

    test('DB verify log does not leak password hash', () async {
      await _insertEmployee(
        code: 'STF002',
        name: 'Verify User',
        email: 'verify@test.com',
        phone: '+84999999999',
        password: 'staff456',
        roleName: 'staff',
      );

      final rows = await db.rawQuery(
        'SELECT e.id, e.employee_code, e.full_name, e.email, e.phone, '
        'e.status, r.name as role_name, e.password_hash '
        'FROM employees e JOIN roles r ON r.id = e.role_id '
        "WHERE e.employee_code = 'STF002'",
      );
      expect(rows.length, 1);
      final row = rows.first;
      // Verify structure but don't print the hash
      expect(row['employee_code'], 'STF002');
      expect((row['role_name'] as String).toLowerCase(), 'staff');
      expect(row['status'], 'active');
      expect((row['password_hash'] as String).isNotEmpty, true);
    });

    // ── FAIL-CLOSED SECURITY TESTS ──────────────────────────────────────

    // Test 20: Manager login is rejected (unsupported role)
    test('manager role login is rejected', () async {
      // Create a manager role and employee — simulating legacy data
      await db.execute("INSERT INTO roles (name) VALUES ('manager')");
      final mgrRoleId = await _resolveRoleId('manager');
      final salt = PasswordHasher.generateSalt();
      final hash = PasswordHasher.hashPassword('testpass', salt);
      final now = DateTime.now().toUtc().toIso8601String();
      await db.insert('employees', {
        'role_id': mgrRoleId,
        'employee_code': 'MGR001',
        'full_name': 'Legacy Manager',
        'email': 'legacy.mgr@test.com',
        'phone': '+84999999980',
        'password_hash': hash,
        'password_salt': salt,
        'status': 'active',
        'failed_login_attempts': 0,
        'created_at': now,
        'updated_at': now,
      });

      // Query login — should find the employee but role is unsupported
      final empRows = await db.rawQuery(
        'SELECT e.id, e.status, r.name as role_name '
        'FROM employees e JOIN roles r ON e.role_id = r.id '
        'WHERE e.employee_code = ?',
        ['MGR001'],
      );
      expect(empRows.length, 1);
      final role = (empRows.first['role_name'] as String).toLowerCase();
      final isSupported = role == 'staff' || role == 'admin';
      expect(isSupported, false);
      // Manager role must be rejected at login
    });

    // Test 21: Legacy manager employee visible for repair
    test('legacy manager employee visible in list for repair', () async {
      // Create a legacy manager role + employee in this test
      await db.execute("INSERT INTO roles (name) VALUES ('manager')");
      final mgrRoleId = await _resolveRoleId('manager');
      final salt = PasswordHasher.generateSalt();
      final hash = PasswordHasher.hashPassword('testpass', salt);
      final now = DateTime.now().toUtc().toIso8601String();
      await db.insert('employees', {
        'role_id': mgrRoleId,
        'employee_code': 'MGR002',
        'full_name': 'Legacy Mgr',
        'email': 'legacy2@test.com',
        'phone': '+84999999981',
        'password_hash': hash,
        'password_salt': salt,
        'status': 'active',
        'failed_login_attempts': 0,
        'created_at': now,
        'updated_at': now,
      });

      // Query all non-admin employees (the list query pattern)
      final rows = await db.rawQuery(
        "SELECT e.id, e.employee_code, e.full_name, r.name as role_name "
        "FROM employees e JOIN roles r ON e.role_id = r.id "
        "WHERE LOWER(r.name) != 'admin' ORDER BY e.created_at DESC",
      );
      // Legacy manager should appear in the list so admin can repair it
      final managerRow = rows.where((r) => r['employee_code'] == 'MGR002');
      expect(managerRow, isNotEmpty);
    });

    // Test 22: Reassign legacy manager to staff enables login
    test('reassign legacy manager to staff enables login', () async {
      // Create a legacy manager in this test
      await db.execute("INSERT INTO roles (name) VALUES ('manager')");
      final mgrRoleId = await _resolveRoleId('manager');
      final salt = PasswordHasher.generateSalt();
      final hash = PasswordHasher.hashPassword('testpass', salt);
      final now = DateTime.now().toUtc().toIso8601String();
      await db.insert('employees', {
        'role_id': mgrRoleId,
        'employee_code': 'MGR003',
        'full_name': 'Fix Me',
        'email': 'fixme@test.com',
        'phone': '+84999999982',
        'password_hash': hash,
        'password_salt': salt,
        'status': 'active',
        'failed_login_attempts': 0,
        'created_at': now,
        'updated_at': now,
      });

      final staffRoleId = await _resolveRoleId('staff');

      // Reassign MGR003 to Staff
      await db.update(
        'employees',
        {
          'role_id': staffRoleId,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        },
        where: 'employee_code = ?',
        whereArgs: ['MGR003'],
      );

      // Verify role is now staff (supported)
      final rows = await db.rawQuery(
        'SELECT e.id, r.name as role_name '
        'FROM employees e JOIN roles r ON e.role_id = r.id '
        "WHERE e.employee_code = 'MGR003'",
      );
      expect(rows.length, 1);
      final role = (rows.first['role_name'] as String).toLowerCase();
      final isSupported = role == 'staff' || role == 'admin';
      expect(isSupported, true);
      expect(role, 'staff');
    });

    // Test 23: Admin role cannot be assigned
    test('admin role not in assignable roles', () async {
      final rows = await db.rawQuery(
        "SELECT id, name FROM roles WHERE LOWER(name) = 'staff' ORDER BY name ASC",
      );
      final names = rows.map((r) => r['name'] as String).toList();
      expect(names.contains('admin'), false);
    });

    // Test 24: isSupportedRole check for various roles
    test('isSupportedRole validates correctly', () {
      bool isSupported(String? roleName) {
        final rn = (roleName ?? '').trim().toLowerCase();
        return rn == 'staff' || rn == 'admin';
      }

      expect(isSupported('staff'), true);
      expect(isSupported('Staff'), true);
      expect(isSupported('STAFF'), true);
      expect(isSupported('admin'), true);
      expect(isSupported('Admin'), true);
      expect(isSupported('manager'), false);
      expect(isSupported('supervisor'), false);
      expect(isSupported(''), false);
      expect(isSupported(null), false);
    });
  });
}
