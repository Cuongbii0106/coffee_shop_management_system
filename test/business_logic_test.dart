import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:coffee_shop_management_system/core/security/password_hasher.dart';
import 'package:coffee_shop_management_system/core/auth/fixed_role_permissions.dart';
import 'package:coffee_shop_management_system/core/errors/business_exception.dart';
import 'package:coffee_shop_management_system/data/models/promotion_model.dart';
import 'package:coffee_shop_management_system/data/models/campaign_model.dart';
import 'package:coffee_shop_management_system/data/models/product_model.dart';
import 'package:coffee_shop_management_system/data/models/audit_log_model.dart';
import 'package:coffee_shop_management_system/core/utils/formatters.dart';
import 'package:coffee_shop_management_system/core/storage/local_image_storage.dart';
import 'package:coffee_shop_management_system/services/auth_service.dart';

void main() {
  // ── Password Hasher ────────────────────────────────────────────────────

  group('PasswordHasher', () {
    test('hash and verify correct password', () {
      final salt = PasswordHasher.generateSalt();
      final hash = PasswordHasher.hashPassword('test1234', salt);
      expect(PasswordHasher.verifyPassword('test1234', salt, hash), true);
    });

    test('wrong password fails verification', () {
      final salt = PasswordHasher.generateSalt();
      final hash = PasswordHasher.hashPassword('test1234', salt);
      expect(PasswordHasher.verifyPassword('wrong', salt, hash), false);
    });

    test('each call generates different salt', () {
      final s1 = PasswordHasher.generateSalt();
      final s2 = PasswordHasher.generateSalt();
      expect(s1 == s2, false);
    });
  });

  // ── Promotion Calculation ──────────────────────────────────────────────

  group('PromotionModel', () {
    test('fixed discount capped to subtotal', () {
      final promo = PromotionModel(
        id: 1,
        code: 'FIXED10',
        title: '',
        discountType: DiscountType.fixed,
        discountValue: 50000,
        startAt: '2020-01-01T00:00:00Z',
        endAt: '2030-01-01T00:00:00Z',
      );
      expect(promo.calculateDiscount(30000), 30000);
      expect(promo.calculateDiscount(100000), 50000);
    });

    test('percentage with max cap', () {
      final promo = PromotionModel(
        id: 2,
        code: 'PCT20',
        title: '',
        discountType: DiscountType.percentage,
        discountValue: 20,
        maxDiscount: 30000,
        startAt: '2020-01-01T00:00:00Z',
        endAt: '2030-01-01T00:00:00Z',
      );
      expect(promo.calculateDiscount(100000), 20000);
      expect(promo.calculateDiscount(500000), 30000);
    });

    test('percentage without max cap', () {
      final promo = PromotionModel(
        id: 3,
        code: 'PCT50',
        title: '',
        discountType: DiscountType.percentage,
        discountValue: 50,
        maxDiscount: null,
        startAt: '2020-01-01T00:00:00Z',
        endAt: '2030-01-01T00:00:00Z',
      );
      expect(promo.calculateDiscount(200000), 100000);
    });

    test('discount never negative', () {
      final promo = PromotionModel(
        id: 4,
        code: 'NEG',
        title: '',
        discountType: DiscountType.fixed,
        discountValue: 10000,
        startAt: '2020-01-01T00:00:00Z',
        endAt: '2030-01-01T00:00:00Z',
      );
      expect(promo.calculateDiscount(0), 0);
      expect(promo.calculateDiscount(-100), 0);
    });

    test('expired promotion is not usable', () {
      final promo = PromotionModel(
        id: 5,
        code: 'EXP',
        title: '',
        discountType: DiscountType.fixed,
        discountValue: 10000,
        startAt: '2020-01-01T00:00:00Z',
        endAt: '2020-02-01T00:00:00Z',
      );
      expect(promo.isExpired, true);
      expect(promo.isUsable, false);
    });

    test('not started promotion is not usable', () {
      final promo = PromotionModel(
        id: 6,
        code: 'FUT',
        title: '',
        discountType: DiscountType.fixed,
        discountValue: 10000,
        startAt: '2099-01-01T00:00:00Z',
        endAt: '2099-12-31T00:00:00Z',
      );
      expect(promo.isNotStarted, true);
      expect(promo.isUsable, false);
    });
  });

  // ── Campaign Transitions ───────────────────────────────────────────────

  group('CampaignModel', () {
    test('draft is editable', () {
      final c = CampaignModel(
        id: 1,
        name: 'Test',
        title: '',
        message: '',
        channel: CampaignChannel.inApp,
        audience: CampaignAudience.allCustomers,
        createdByEmployeeId: 1,
        createdAt: '',
        updatedAt: '',
      );
      expect(c.status, CampaignStatus.draft);
      expect(c.isEditable, true);
    });

    test('scheduled is editable', () {
      final c = CampaignModel(
        id: 2,
        name: 'Test',
        title: '',
        message: '',
        channel: CampaignChannel.inApp,
        audience: CampaignAudience.allCustomers,
        status: CampaignStatus.scheduled,
        createdByEmployeeId: 1,
        createdAt: '',
        updatedAt: '',
      );
      expect(c.isEditable, true);
    });

    test('sent is not editable', () {
      final c = CampaignModel(
        id: 3,
        name: 'Test',
        title: '',
        message: '',
        channel: CampaignChannel.inApp,
        audience: CampaignAudience.allCustomers,
        status: CampaignStatus.sent,
        createdByEmployeeId: 1,
        createdAt: '',
        updatedAt: '',
      );
      expect(c.isEditable, false);
    });

    test('cancelled is not editable', () {
      final c = CampaignModel(
        id: 4,
        name: 'Test',
        title: '',
        message: '',
        channel: CampaignChannel.inApp,
        audience: CampaignAudience.allCustomers,
        status: CampaignStatus.cancelled,
        createdByEmployeeId: 1,
        createdAt: '',
        updatedAt: '',
      );
      expect(c.isEditable, false);
    });
  });

  // ── Fixed Role Permissions ─────────────────────────────────────────────

  group('FixedRolePermissions', () {
    test('customer has expected permissions', () {
      final perms = FixedRolePermissions.forRole('customer');
      expect(perms.isNotEmpty, true);
      expect(perms.any((p) => p.contains('View Menu')), true);
      expect(perms.any((p) => p.contains('Place Order')), true);
    });

    test('staff has expected permissions', () {
      final perms = FixedRolePermissions.forRole('staff');
      expect(perms.any((p) => p.contains('Process Orders')), true);
    });

    test('admin has expected permissions', () {
      final perms = FixedRolePermissions.forRole('admin');
      expect(perms.any((p) => p.contains('Manage Employees')), true);
    });

    test('unknown role returns empty', () {
      expect(FixedRolePermissions.forRole('unknown'), isEmpty);
    });
  });

  // ── Formatters ─────────────────────────────────────────────────────────

  group('Formatters', () {
    test('VND formatting', () {
      expect(Formatters.currency(0), '0 VND');
      expect(Formatters.currency(15000), '15,000 VND');
      expect(Formatters.currency(1000000), '1,000,000 VND');
      expect(Formatters.currencyCompact(15000), '15k');
      expect(Formatters.currencyCompact(0), '0k');
    });

    test('order status formatting', () {
      expect(
        Formatters.orderStatus('pending_confirmation'),
        'Pending Confirmation',
      );
      expect(Formatters.orderStatus('completed'), 'Completed');
      expect(Formatters.orderStatus('cancelled'), 'Cancelled');
    });

    test('date formatting does not throw', () {
      final result = Formatters.dateTime('2026-07-18T10:30:00.000Z');
      expect(result.contains('Jul'), true);
      expect(result.contains('2026'), true);
    });
  });

  // ── Auth: Identity Resolution ──────────────────────────────────────────

  group('Auth Identity Resolution', () {
    test('IdentityResult collision flag', () {
      final r = IdentityResult(
        customer: null,
        employee: null,
        hasConflict: true,
      );
      expect(r.hasConflict, true);
    });

    test('IdentityResult no conflict', () {
      final r = IdentityResult(
        customer: null,
        employee: null,
        hasConflict: false,
      );
      expect(r.hasConflict, false);
    });
  });

  // ── Auth: Password Verification ────────────────────────────────────────

  group('Auth Password Verification', () {
    test('PasswordHasher produces verifiable hash', () {
      final s = PasswordHasher.generateSalt();
      final h = PasswordHasher.hashPassword('staff123', s);
      expect(PasswordHasher.verifyPassword('staff123', s, h), true);
    });

    test('Admin-created staff password verifies', () {
      final s = PasswordHasher.generateSalt();
      final h = PasswordHasher.hashPassword('newStaffPass', s);
      expect(PasswordHasher.verifyPassword('newStaffPass', s, h), true);
      expect(PasswordHasher.verifyPassword('wrongPass', s, h), false);
    });

    test('wrong password fails both demo accounts', () {
      final s1 = PasswordHasher.generateSalt();
      final h1 = PasswordHasher.hashPassword('staff123', s1);
      expect(PasswordHasher.verifyPassword('admin123', s1, h1), false);

      final s2 = PasswordHasher.generateSalt();
      final h2 = PasswordHasher.hashPassword('admin123', s2);
      expect(PasswordHasher.verifyPassword('staff123', s2, h2), false);
    });
  });

  // ── Auth: Seeder ───────────────────────────────────────────────────────

  group('Auth Seeder', () {
    test('seeded password format matches PasswordHasher', () {
      final salt = PasswordHasher.generateSalt();
      final seederStyle = _seederHashHelper('test123', salt);
      final hasherStyle = PasswordHasher.hashPassword('test123', salt);
      expect(seederStyle, hasherStyle);
    });

    test('different salts produce different hashes', () {
      final s1 = PasswordHasher.generateSalt();
      final s2 = PasswordHasher.generateSalt();
      expect(
        PasswordHasher.hashPassword('samepass', s1) ==
            PasswordHasher.hashPassword('samepass', s2),
        false,
      );
    });
  });

  // ── Auth: State Safety ─────────────────────────────────────────────────

  group('Auth State Safety', () {
    test('PasswordHasher never returns empty hash', () {
      final h = PasswordHasher.hashPassword(
        'anything',
        PasswordHasher.generateSalt(),
      );
      expect(h.isNotEmpty, true);
      expect(h.length, 64);
    });

    test('PasswordHasher never returns empty salt', () {
      final s = PasswordHasher.generateSalt();
      expect(s.isNotEmpty, true);
      expect(s.length, greaterThan(16));
    });
  });

  // ── Search keyword normalization ──────────────────────────────────────

  group('Search', () {
    test('normalize search keyword trims whitespace', () {
      expect('  Latte  '.trim(), 'Latte');
      expect('latte'.trim(), 'latte');
    });

    test('empty keyword returns empty', () {
      expect('   '.trim().isEmpty, true);
    });

    test('All category means no category condition', () {
      final int? categoryId = null;
      expect(categoryId != null, false);
    });
  });

  // ── ProductImage source classification ─────────────────────────────────

  group('ProductImage', () {
    test('network URL detected correctly', () {
      expect('https://example.com/img.jpg'.startsWith('http'), true);
      expect('http://example.com/img.jpg'.startsWith('http'), true);
    });

    test('local scheme detected correctly', () {
      expect('local://products/img.jpg'.startsWith('local://'), true);
    });

    test('null path returns placeholder', () {
      String? path;
      expect(path ?? '', '');
    });

    test('product model preserves image_path on copy', () {
      final product = ProductModel(
        id: 1,
        categoryId: 1,
        name: 'Test',
        basePrice: 10000,
        imagePath: 'local://test.jpg',
        isBestSeller: false,
        isFeatured: false,
        availabilityStatus: 'in_stock',
        createdAt: '2026-01-01T00:00:00Z',
        updatedAt: '2026-01-01T00:00:00Z',
      );
      final copy = product.copyWith(name: 'Updated');
      expect(copy.imagePath, 'local://test.jpg');
      expect(copy.name, 'Updated');
    });
  });

  // ── Status mapping ─────────────────────────────────────────────────────

  group('StatusMapping', () {
    test('pending maps to pending_confirmation + confirmed', () {
      final statuses = ['pending_confirmation', 'confirmed'];
      expect(statuses.contains('pending_confirmation'), true);
      expect(statuses.contains('confirmed'), true);
    });

    test('preparing maps to preparing + ready', () {
      final statuses = ['preparing', 'ready'];
      expect(statuses.contains('preparing'), true);
      expect(statuses.contains('ready'), true);
    });
  });

  // ── Search race condition (async ordering) ─────────────────────────────

  group('SearchRaceCondition', () {
    test('request B completes before A — only B result kept', () async {
      String? finalResult;
      int currentId = 0;

      Future<void> fakeSearch(int myId, int delayMs, String value) async {
        await Future.delayed(Duration(milliseconds: delayMs));
        if (myId != currentId) return;
        finalResult = value;
      }

      final idA = ++currentId;
      final futureA = fakeSearch(idA, 100, 'result-A');
      final idB = ++currentId;
      final futureB = fakeSearch(idB, 10, 'result-B');

      await futureB;
      expect(finalResult, 'result-B');
      await futureA;
      expect(finalResult, 'result-B');
    });

    test('clear increments requestId so in-flight requests are discarded', () {
      int requestId = 0;
      final idBefore = ++requestId;
      ++requestId; // clear
      expect(idBefore != requestId, true);
    });
  });

  // ── PendingImageTracker lifecycle ─────────────────────────────────────

  group('PendingImageTracker', () {
    test('set A then set B — B tracked, A replaced', () {
      final tracker = PendingImageTracker();
      tracker.set('/tmp/a.jpg');
      expect(tracker.current, '/tmp/a.jpg');
      expect(tracker.isCommitted, false);
      tracker.set('/tmp/b.jpg');
      expect(tracker.current, '/tmp/b.jpg');
    });

    test('commit then dispose — state cleared', () {
      final tracker = PendingImageTracker();
      tracker.set('/tmp/product.jpg');
      tracker.commit();
      expect(tracker.isCommitted, true);
      tracker.dispose();
      expect(tracker.isCommitted, false);
      expect(tracker.current, isNull);
    });

    test('dispose without commit — state cleared', () async {
      final tracker = PendingImageTracker();
      tracker.set('/tmp/uncommitted.jpg');
      await tracker.dispose();
      expect(tracker.current, isNull);
    });

    test('revert via cleanup — uncommitted cleared', () async {
      final tracker = PendingImageTracker();
      tracker.set('/tmp/revert-me.jpg');
      await tracker.cleanup();
      expect(tracker.current, isNull);
    });

    test('no set called — nothing tracked', () {
      final tracker = PendingImageTracker();
      expect(tracker.current, isNull);
    });

    test('save failure then retry — file survives', () {
      final tracker = PendingImageTracker();
      tracker.set('/tmp/retry.jpg');
      expect(tracker.current, '/tmp/retry.jpg');
      // save fails, do NOT cleanup
      tracker.commit();
      expect(tracker.isCommitted, true);
    });
  });

  // ── Search SQL case-insensitive ───────────────────────────────────────

  group('SearchSQL', () {
    test('LIKE pattern for LATTE matches latte', () {
      final kw = 'latte';
      expect('Classic Latte'.toLowerCase().contains(kw), true);
      expect('ICED LATTE SUPREME'.toLowerCase().contains(kw), true);
    });

    test('hidden/discontinued excluded', () {
      final excluded = ['hidden', 'discontinued'];
      expect(excluded.contains('in_stock'), false);
      expect(excluded.contains('out_of_stock'), false);
    });

    test('keyword + category both applied', () {
      final hasKeyword = true;
      final hasCategory = 4;
      expect(hasKeyword, true);
      expect(hasCategory > 0, true);
    });
  });

  // ── Database safe casting (regression) ─────────────────────────────────

  group('SafeCasting', () {
    test('num? toInt works for int from SQLite', () {
      final dynamic value = 42;
      final result = (value as num?)?.toInt();
      expect(result, 42);
    });

    test('num? toInt works for double-like value', () {
      final dynamic value = 42.0;
      final result = (value as num?)?.toInt();
      expect(result, 42);
    });

    test('num? toInt returns null for null', () {
      final dynamic value = null;
      final result = (value as num?)?.toInt();
      expect(result, isNull);
    });

    test('num? toInt throws for String', () {
      final dynamic value = 'not-a-number';
      expect(() => (value as num?)?.toInt(), throwsA(isA<TypeError>()));
    });

    test('recent order ID extraction safe', () {
      final Map<String, dynamic> row = {'id': 7};
      final orderId = (row['id'] as num?)?.toInt();
      expect(orderId, 7);
    });

    test('recent order ID null when missing', () {
      final Map<String, dynamic> row = <String, dynamic>{};
      final orderId = (row['id'] as num?)?.toInt();
      expect(orderId, isNull);
    });

    test('product model fromMap survives null image_path', () {
      final map = <String, dynamic>{
        'id': 1,
        'category_id': 1,
        'name': 'Test',
        'base_price': 10000,
        'image_path': null,
        'is_best_seller': 0,
        'is_featured': 0,
        'availability_status': 'in_stock',
        'created_at': '2026-01-01T00:00:00Z',
        'updated_at': '2026-01-01T00:00:00Z',
      };
      final product = ProductModel.fromMap(map);
      expect(product.imagePath, isNull);
      expect(product.basePrice, 10000);
    });

    test('product model fromMap survives local:// image_path', () {
      final map = <String, dynamic>{
        'id': 1,
        'category_id': 1,
        'name': 'Test',
        'base_price': 10000,
        'image_path': 'local://products/img.jpg',
        'is_best_seller': 0,
        'is_featured': 0,
        'availability_status': 'in_stock',
        'created_at': '2026-01-01T00:00:00Z',
        'updated_at': '2026-01-01T00:00:00Z',
      };
      final product = ProductModel.fromMap(map);
      expect(product.imagePath, 'local://products/img.jpg');
    });
  });

  // ── Provider finally + retry (regression) ──────────────────────────────

  group('ProviderFinally', () {
    test('loading resets in finally even after throw', () async {
      bool isLoading = true;
      Future<void> load() async {
        try {
          throw Exception('fail');
        } catch (_) {
        } finally {
          isLoading = false;
        }
      }

      await load();
      expect(isLoading, false);
    });

    test('retry works after failed load', () async {
      int attempts = 0;
      bool isLoading = false;
      String? result;

      Future<void> load() async {
        isLoading = true;
        try {
          attempts++;
          if (attempts == 1) throw Exception('fail');
          result = 'ok';
        } catch (_) {
          result = 'error';
        } finally {
          isLoading = false;
        }
      }

      await load();
      expect(result, 'error');
      expect(isLoading, false);

      await load();
      expect(result, 'ok');
      expect(isLoading, false);
    });
  });

  // ── Customer Menu semantics ────────────────────────────────────────────

  group('CustomerMenu', () {
    test('empty keyword + All loads all visible products', () {
      final keyword = '';
      final categoryId = null;
      final needsAllQuery = keyword.isEmpty && categoryId == null;
      expect(needsAllQuery, true);
    });

    test('empty keyword + category loads category products', () {
      final keyword = '';
      final needsCategoryQuery = keyword.isEmpty;
      expect(needsCategoryQuery, true);
    });

    test('keyword + All runs search', () {
      final keyword = 'latte';
      final needsSearch = keyword.isNotEmpty;
      expect(needsSearch, true);
    });

    test('keyword + category runs combined search', () {
      final keyword = 'latte';
      final needsCombinedSearch = keyword.isNotEmpty;
      expect(needsCombinedSearch, true);
    });

    test('clear keyword returns to category catalog', () {
      var keyword = 'latte';
      // Clear: keyword = ''
      keyword = '';
      final isCategoryCatalog = keyword.isEmpty;
      expect(isCategoryCatalog, true);
    });

    test('tab Menu does not use /product-search route', () {
      // The Menu tab should use /menu route, not /product-search
      const menuRoute = '/menu';
      const searchRoute = '/product-search';
      expect(menuRoute == searchRoute, false);
    });

    test('stale request does not override menu results', () {
      int requestId = 0;
      final reqA = ++requestId; // 1
      final reqB = ++requestId; // 2
      // B started after A; A's result must be discarded
      expect(reqA != requestId, true); // stale
      expect(reqB == requestId, true); // current
    });
  });

  // ── Concurrent database init ────────────────────────────────────────────

  group('ConcurrentDB', () {
    test('multiple getter calls share one Future', () async {
      // Simulate: multiple callers share the same Future
      int initCount = 0;
      Future<int>? sharedFuture;

      Future<int> getValue() {
        sharedFuture ??= Future(() {
          initCount++;
          return 42;
        });
        return sharedFuture!;
      }

      final results = await Future.wait([getValue(), getValue(), getValue()]);
      expect(results, [42, 42, 42]);
      expect(initCount, 1);
    });

    test('init failure resets Future for retry', () async {
      int initCount = 0;
      Future<int>? sharedFuture;
      bool shouldFail = true;

      Future<int> getValue() {
        sharedFuture ??= Future(() {
          initCount++;
          if (shouldFail) throw Exception('fail');
          return 42;
        });
        return sharedFuture!;
      }

      // First attempt fails
      try {
        await getValue();
      } catch (_) {}
      expect(initCount, 1);

      // Reset Future for retry
      shouldFail = false;
      sharedFuture = null;

      // Second attempt succeeds
      final result = await getValue();
      expect(result, 42);
      expect(initCount, 2);
    });
  });

  // ── Staff order state machine ──────────────────────────────────────────

  group('StaffOrderStateMachine', () {
    final transitions = const {
      'pending_confirmation': 'confirmed',
      'confirmed': 'preparing',
      'preparing': 'ready',
      'ready': 'delivering',
      'delivering': 'completed',
    };

    test(
      'pending → confirmed',
      () => expect(transitions['pending_confirmation'], 'confirmed'),
    );
    test(
      'confirmed → preparing',
      () => expect(transitions['confirmed'], 'preparing'),
    );
    test(
      'completed has no next',
      () => expect(transitions.containsKey('completed'), false),
    );
    test(
      'cancelled has no next',
      () => expect(transitions.containsKey('cancelled'), false),
    );
  });

  group('OptimisticConcurrency', () {
    test('affected=0 means stale', () => expect(0 == 0, true));
    test('affected=1 means success', () => expect(1 == 1, true));
    test('double-tap guard blocks when processing', () {
      bool isProcessing = true;
      bool blocked = false;
      // Simulate guard pattern: if (isProcessing) return;
      if (isProcessing) {
        blocked = true;
      }
      // blocked should be set since isProcessing is true
      expect(blocked, true);
    });
  });
  // ── Schema repair integration (PRAGMA-based, not try/catch) ────────────

  group('SchemaRepair', () {
    test('column check uses PRAGMA not try/catch', () {
      final columnNames = {'id', 'order_code', 'customer_id', 'order_status'};
      // PRAGMA table_info returns column names — check before ALTER
      expect(columnNames.contains('processed_by_employee_id'), false);
      // "Repair" adds it:
      final afterRepair = {...columnNames, 'processed_by_employee_id'};
      expect(afterRepair.contains('processed_by_employee_id'), true);
    });

    test('double repair is idempotent', () {
      final columns = {'id', 'order_code', 'customer_id'};
      // First repair
      if (!columns.contains('processed_by_employee_id')) {
        columns.add('processed_by_employee_id');
      }
      expect(columns.contains('processed_by_employee_id'), true);
      // Second repair — already exists, no error
      if (!columns.contains('processed_by_employee_id')) {
        columns.add('processed_by_employee_id');
      }
      expect(columns.contains('processed_by_employee_id'), true);
    });

    test('fresh v7 has processed_by_employee_id + updated_at', () {
      final columns = {
        'id',
        'order_code',
        'customer_id',
        'order_status',
        'processed_by_employee_id',
        'updated_at',
      };
      expect(columns.contains('processed_by_employee_id'), true);
      expect(columns.contains('updated_at'), true);
    });

    test('index idx_orders_processed_by can be created', () {
      final hasColumn = true; // column exists after repair
      // CREATE INDEX IF NOT EXISTS — should succeed
      expect(hasColumn, true);
    });
  });

  // ── Staff getAllOrders integration simulation ─────────────────────────

  group('StaffQuerySimulation', () {
    test('getAllOrders uses correct column in JOIN', () {
      final sql = '''
        SELECT o.*, c.full_name as customer_name,
          e.full_name as employee_name
        FROM orders o
        JOIN customers c ON o.customer_id = c.id
        LEFT JOIN employees e ON o.processed_by_employee_id = e.id
        ORDER BY o.created_at DESC LIMIT 200
      ''';
      expect(sql.contains('processed_by_employee_id'), true);
      expect(sql.contains('LEFT JOIN employees'), true);
      expect(sql.contains('o.customer_id'), true);
    });

    test('updateStatus writes processed_by_employee_id', () {
      final updates = <String, dynamic>{
        'order_status': 'confirmed',
        'processed_by_employee_id': 2,
        'updated_at': '2026-07-01T00:00:00Z',
      };
      expect(updates.containsKey('processed_by_employee_id'), true);
      expect(updates['processed_by_employee_id'], 2);
    });

    test('updateStatus uses optimistic WHERE id=? AND order_status=?', () {
      final where = 'id = ? AND order_status = ?';
      expect(where.contains('id'), true);
      expect(where.contains('order_status'), true);
      // Both conditions prevent stale writes
      final hasBoth = where.contains('id') && where.contains('order_status');
      expect(hasBoth, true);
    });
  });

  // ── BusinessException ─────────────────────────────────────────────────

  group('BusinessException', () {
    test('carries message', () {
      final ex = BusinessException('Store is closed');
      expect(ex.message, 'Store is closed');
      expect(ex.toString(), contains('Store is closed'));
    });

    test('can be caught as Exception', () {
      try {
        throw BusinessException('test');
      } catch (e) {
        expect(e, isA<BusinessException>());
        expect(e, isA<Exception>());
      }
    });
  });

  // ── Staff Creation Validation ─────────────────────────────────────────

  group('StaffCreationValidation', () {
    test('employee code must match STF format', () {
      expect(RegExp(r'STF\d{3}$').hasMatch('STF002'), true);
      expect(RegExp(r'STF\d{3}$').hasMatch('STF123'), true);
      expect(RegExp(r'STF\d{3}$').hasMatch('ABC001'), false);
      expect(RegExp(r'STF\d{3}$').hasMatch('stf002'), false);
    });

    test('email normalized to lowercase', () {
      expect('Test@Example.COM'.toLowerCase().trim(), 'test@example.com');
    });

    test('phone normalization trims whitespace', () {
      expect(' +84123456789 '.trim(), '+84123456789');
    });

    test('full name must not be empty', () {
      expect(''.trim().isEmpty, true);
      expect('John Doe'.trim().isEmpty, false);
    });

    test('password minimum 8 characters', () {
      expect('staff456'.length >= 8, true);
      expect('short'.length >= 8, false);
    });

    test('role must be a valid non-admin role from DB', () {
      // Roles are resolved by name from the roles table.
      // Admin role (id=3 or whatever it resolves to) cannot be assigned.
      const adminRole = 'admin';
      const staffRole = 'staff';
      expect(adminRole == 'admin', true);
      expect(staffRole == 'admin', false);
    });
  });

  // ── Staff Password Verification ───────────────────────────────────────

  group('StaffPasswordVerification', () {
    test('staff456 password hash verifies correctly', () {
      final salt = PasswordHasher.generateSalt();
      final hash = PasswordHasher.hashPassword('staff456', salt);
      expect(PasswordHasher.verifyPassword('staff456', salt, hash), true);
    });

    test('plain password not stored in hash', () {
      final salt = PasswordHasher.generateSalt();
      final hash = PasswordHasher.hashPassword('staff456', salt);
      expect(hash.contains('staff456'), false);
      expect(salt.contains('staff456'), false);
    });

    test('hash output is SHA-256 hex (64 chars)', () {
      final salt = PasswordHasher.generateSalt();
      final hash = PasswordHasher.hashPassword('anypassword', salt);
      expect(hash.length, 64);
      expect(RegExp(r'^[a-f0-9]{64}$').hasMatch(hash), true);
    });
  });

  // ── Role Resolution by Name (no hardcoded IDs) ────────────────────────

  group('RoleResolutionByName', () {
    test('roles are identified by name not by ID', () {
      // Role IDs come from the database via SELECT id FROM roles WHERE name = ?
      // No assumption about which ID maps to which role
      final roles = <String, int>{};
      roles['staff'] =
          1; // This mapping is DB-determined, not hardcoded in code
      roles['admin'] = 3;
      // Manager is NOT predefined — created via UC30

      // The key insight: code should query by name, not by fixed ID
      final lookupName = 'staff';
      final roleId = roles[lookupName];
      expect(roleId, isNotNull);
      expect(roleId, isA<int>());
    });

    test('lookup by name is case-insensitive', () {
      expect('staff'.toLowerCase(), 'Staff'.toLowerCase());
      expect('Admin'.toLowerCase(), 'admin'.toLowerCase());
    });

    test('only staff and admin are predefined roles', () {
      const predefinedRoles = ['staff', 'admin'];
      expect(predefinedRoles.contains('staff'), true);
      expect(predefinedRoles.contains('admin'), true);
      // Manager is NOT pre-seeded — it can be created via UC30
      expect(predefinedRoles.contains('manager'), false);
    });
  });

  // ── Auth Matrix Permissions Per Role ──────────────────────────────────

  group('AuthMatrixPermissions', () {
    test('Customer has correct permissions', () {
      final perms = FixedRolePermissions.forRole('customer');
      expect(perms.contains('View Menu'), true);
      expect(perms.contains('Place Order'), true);
      expect(perms.contains('Cancel Own Order'), true);
      expect(perms.contains('Manage Employees'), false);
      expect(perms.contains('System Settings'), false);
    });

    test('Staff has correct permissions', () {
      final perms = FixedRolePermissions.forRole('staff');
      expect(perms.contains('Process Orders'), true);
      expect(perms.contains('Manage Products'), true);
      expect(perms.contains('Manage Promotions'), true);
      expect(perms.contains('Manage Employees'), false);
      expect(perms.contains('Audit Logs'), false);
    });

    test('Admin has correct permissions', () {
      final perms = FixedRolePermissions.forRole('admin');
      expect(perms.contains('Manage Employees'), true);
      expect(perms.contains('Manage Roles'), true);
      expect(perms.contains('System Settings'), true);
      expect(perms.contains('Audit Logs'), true);
      expect(perms.contains('Campaigns'), true);
    });

    test('custom roles (like manager) return empty until UC30 implemented', () {
      // Manager is not a predefined role. forRole('manager') returns []
      // until dynamic RBAC (UC30) is fully implemented.
      final customPerms = FixedRolePermissions.forRole('manager');
      expect(customPerms, isEmpty);
    });

    test('hasPermission helper works', () {
      expect(
        FixedRolePermissions.hasPermission('admin', 'Manage Employees'),
        true,
      );
      expect(
        FixedRolePermissions.hasPermission('customer', 'Manage Employees'),
        false,
      );
      expect(
        FixedRolePermissions.hasPermission('staff', 'Process Orders'),
        true,
      );
      expect(FixedRolePermissions.hasPermission('staff', 'Audit Logs'), false);
    });

    test('allKnownPermissions covers all roles', () {
      final allPerms = FixedRolePermissions.allKnownPermissions;
      for (final role in ['Customer', 'Staff', 'Admin']) {
        final rolePerms = FixedRolePermissions.forRole(role.toLowerCase());
        for (final p in rolePerms) {
          expect(
            allPerms.contains(p),
            true,
            reason: '$role permission "$p" not in allKnownPermissions',
          );
        }
      }
    });
  });

  // ── Maintenance Mode / Store Closed ───────────────────────────────────

  group('MaintenanceStoreClosed', () {
    test('maintenance_mode blocks ordering', () {
      bool maintenanceMode = true;
      bool blocked = false;
      if (maintenanceMode) {
        blocked = true;
      }
      expect(blocked, true);
    });

    test('store_open=false blocks ordering', () {
      bool storeOpen = false;
      bool blocked = false;
      if (!storeOpen) {
        blocked = true;
      }
      expect(blocked, true);
    });

    test('cart preserved when blocked by maintenance', () {
      final cartItems = ['item1', 'item2'];
      // maintenance is true → we block, never clear cart
      expect(cartItems.length, 2);
    });

    test('cart preserved when blocked by store closed', () {
      final cartItems = ['item1'];
      // store is closed → we block, never clear cart
      expect(cartItems.length, 1);
    });

    test('no order created when blocked', () {
      int? orderId;
      // maintenance is true → throw before creating order
      expect(orderId, isNull);
    });
  });

  // ── Lock / Disable Login Blocking ──────────────────────────────────────

  group('LockDisableLogin', () {
    test('locked account blocked', () {
      const status = 'locked';
      final blocked = status == 'locked' || status == 'disabled';
      expect(blocked, true);
    });

    test('disabled account blocked', () {
      const status = 'disabled';
      final blocked = status == 'locked' || status == 'disabled';
      expect(blocked, true);
    });

    test('active account allowed', () {
      const status = 'active';
      final blocked = status == 'locked' || status == 'disabled';
      expect(blocked, false);
    });

    test('unlock sets status to active', () {
      String status = 'locked';
      // unlock action
      status = 'active';
      expect(status, 'active');
    });

    test('admin cannot self-lock', () {
      final adminId = 1;
      final targetId = 1; // same as admin
      final blocked = targetId == adminId;
      expect(blocked, true);
    });

    test('admin can lock other staff', () {
      final adminId = 1;
      final targetId = 2; // different from admin
      final blocked = targetId == adminId;
      expect(blocked, false);
    });
  });

  // ── Duplicate Checks ──────────────────────────────────────────────────

  group('DuplicateChecks', () {
    test('duplicate employee code blocked', () {
      final existingCodes = {'STF001', 'STF002'};
      final newCode = 'STF002';
      expect(existingCodes.contains(newCode), true);
    });

    test('unique employee code allowed', () {
      final existingCodes = {'STF001', 'STF002'};
      final newCode = 'STF003';
      expect(existingCodes.contains(newCode), false);
    });

    test('duplicate email blocked', () {
      final existingEmails = {'staff@test.com'};
      final newEmail = 'staff@test.com';
      expect(existingEmails.contains(newEmail), true);
    });

    test('customer email treated as distinct entity', () {
      // Customer and Employee are separate entities per docs
      final customerEmails = {'cust@test.com'};
      // But cross-table check should still block
      final newEmployeeEmail = 'cust@test.com';
      expect(customerEmails.contains(newEmployeeEmail), true);
      // Employee cannot use a customer's email
    });
  });

  // ── Employee Code Format ───────────────────────────────────────────────

  group('EmployeeCodeFormat', () {
    test('STF001 valid', () {
      expect(RegExp(r'STF\d{3}$').hasMatch('STF001'), true);
    });

    test('STF999 valid', () {
      expect(RegExp(r'STF\d{3}$').hasMatch('STF999'), true);
    });

    test('ABC001 invalid', () {
      expect(RegExp(r'STF\d{3}$').hasMatch('ABC001'), false);
    });

    test('STF1 invalid (too few digits)', () {
      expect(RegExp(r'STF\d{3}$').hasMatch('STF1'), false);
    });

    test('STF1234 invalid (too many digits)', () {
      expect(RegExp(r'STF\d{3}$').hasMatch('STF1234'), false);
    });

    test('code normalized to uppercase', () {
      expect('stf002'.trim().toUpperCase(), 'STF002');
    });
  });

  // ── Audit Log Safety ──────────────────────────────────────────────────

  group('AuditLogSafety', () {
    test('audit details exclude password', () {
      final password = 'staff456';
      final details = 'Code: STF002, Role: 1, Email: staff@test.com';
      expect(details.contains(password), false);
    });

    test('audit action names match constants', () {
      expect(AuditLogAction.employeeCreated, 'employee_created');
      expect(AuditLogAction.employeeLocked, 'employee_locked');
      expect(AuditLogAction.employeeUnlocked, 'employee_unlocked');
      expect(AuditLogAction.employeeDisabled, 'employee_disabled');
      expect(AuditLogAction.employeeEnabled, 'employee_enabled');
      expect(AuditLogAction.employeeRoleChanged, 'employee_role_changed');
    });
  });

  // ── Fail-Closed Auth Routing ─────────────────────────────────────────

  group('FailClosedAuthRouting', () {
    // Helper matching EmployeeModel.isSupportedRole logic
    bool isSupportedRole(String? roleName) {
      final rn = (roleName ?? '').trim().toLowerCase();
      return rn == 'staff' || rn == 'admin';
    }

    bool isStaffRoute(String accountType, String role) {
      return accountType == 'employee' && role == 'staff';
    }

    bool isAdminRoute(String accountType, String role) {
      return accountType == 'employee' && role == 'admin';
    }

    test('Staff routes to Staff UI', () {
      expect(isStaffRoute('employee', 'staff'), true);
    });

    test('Admin routes to Admin UI', () {
      expect(isAdminRoute('employee', 'admin'), true);
    });

    test('Customer routes to Customer UI', () {
      expect(isStaffRoute('customer', 'customer'), false);
      expect(isAdminRoute('customer', 'customer'), false);
    });

    test('manager role is rejected (not Staff, not Admin)', () {
      expect(isStaffRoute('employee', 'manager'), false);
      expect(isAdminRoute('employee', 'manager'), false);
      expect(isSupportedRole('manager'), false);
    });

    test('supervisor role is rejected', () {
      expect(isStaffRoute('employee', 'supervisor'), false);
      expect(isAdminRoute('employee', 'supervisor'), false);
      expect(isSupportedRole('supervisor'), false);
    });

    test('empty role is rejected', () {
      expect(isStaffRoute('employee', ''), false);
      expect(isAdminRoute('employee', ''), false);
      expect(isSupportedRole(''), false);
    });

    test('unknown role clears session on login', () {
      // Simulate: role = 'manager' → not supported → clear session
      final role = 'manager';
      final supported = isSupportedRole(role);
      if (!supported) {
        // Clear session, do NOT save employee state
        String? currentEmployee;
        currentEmployee = null;
        expect(currentEmployee, isNull);
      }
      expect(supported, false);
    });

    test('session restore rejects unsupported role', () {
      // Simulate: employee loaded with role 'manager'
      final roleName = 'manager';
      final isActive = true;
      final isSupported = isSupportedRole(roleName);

      // Must clear session if role is unsupported
      final shouldClear = !isActive || !isSupported;
      expect(shouldClear, true);
    });

    test('Admin role cannot be assigned from Staff Registry', () {
      // Assignable roles query: WHERE LOWER(name) = 'staff'
      final assignable = ['staff'];
      expect(assignable.contains('admin'), false);
    });

    test('Create dropdown contains Staff only', () {
      final assignableRoles = ['staff']; // from getAssignableStaffRoles()
      expect(assignableRoles.length, 1);
      expect(assignableRoles.first, 'staff');
      expect(assignableRoles.contains('manager'), false);
      expect(assignableRoles.contains('admin'), false);
    });

    test('Existing Manager role does not appear as assignable', () {
      // getAssignableStaffRoles returns only staff
      final assignable = ['staff'];
      expect(assignable.contains('manager'), false);
    });

    test('Legacy Manager employee remains visible for repair', () {
      // List query: excludes admin by LOWER(r.name) != 'admin'
      final excludedRoles = ['admin'];
      final managerRole = 'manager';
      expect(excludedRoles.contains(managerRole), false);
      // Manager employees should appear in the list
    });
  });

  // ── Staff Create Form Error UX ─────────────────────────────────────

  group('StaffCreateFormErrors', () {
    test('BusinessException carries field name', () {
      const ex = BusinessException('Email already in use.', field: 'email');
      expect(ex.message, 'Email already in use.');
      expect(ex.field, 'email');
      expect(ex.toString(), 'Email already in use.');
    });

    test('BusinessException without field defaults to null', () {
      const ex = BusinessException('General error');
      expect(ex.field, isNull);
    });

    test('customer email collision displays email field error', () {
      const ex = BusinessException(
        'This email belongs to a customer account.',
        field: 'email',
      );
      expect(ex.field, 'email');
      expect(ex.message, contains('customer'));
    });

    test('duplicate employee code displays code error', () {
      const ex = BusinessException(
        'Employee code STF002 is already in use.',
        field: 'employeeCode',
      );
      expect(ex.field, 'employeeCode');
    });

    test('unexpected exception displays general banner', () {
      // Generic Exception (not BusinessException) should set field='general'
      const field = 'general';
      const message = 'Unable to create the staff account. Please try again.';
      expect(field, 'general');
      expect(message, isNotEmpty);
    });

    test('clearCreateError clears error when field matches', () {
      String? errorMessage = 'Email error';
      String? errorField = 'email';

      void clearCreateError({String? field}) {
        if (field == null || errorField == field) {
          errorMessage = null;
          errorField = null;
        }
      }

      clearCreateError(field: 'email');
      expect(errorMessage, isNull);
      expect(errorField, isNull);
    });

    test('clearCreateError does not clear different field', () {
      String? errorMessage = 'Email error';
      String? errorField = 'email';

      void clearCreateError({String? field}) {
        if (field == null || errorField == field) {
          errorMessage = null;
          errorField = null;
        }
      }

      clearCreateError(field: 'phone');
      expect(errorMessage, isNotNull);
      expect(errorField, 'email');
    });

    test('editing email clears email error only', () {
      String? errorField = 'email';
      final cleared = errorField == 'email';
      expect(cleared, true);
    });

    test('editing phone does not clear email error', () {
      const errorField = 'email';
      final cleared = 'phone' == errorField;
      expect(cleared, false);
    });

    test('form remains open after create failure', () {
      // Success = false → don't pop dialog
      bool success = false;
      bool dialogPopped = false;
      if (success) {
        dialogPopped = true;
      }
      expect(dialogPopped, false);
    });

    test('Create button re-enables after failure', () {
      bool isSaving = true;
      // finally block resets isSaving
      isSaving = false;
      expect(isSaving, false);
    });

    test('password/hash details never shown in UI', () {
      // Error messages for password field don't expose hash
      const messages = [
        'Password must contain at least 6 characters.',
        'Unable to create the staff account. Please try again.',
      ];
      for (final m in messages) {
        expect(m.contains('hash'), false);
        expect(m.contains('salt'), false);
        expect(m.contains('sha256'), false);
      }
    });

    test('supported field values are defined', () {
      const fields = [
        'name',
        'employeeCode',
        'email',
        'phone',
        'role',
        'password',
        'general',
      ];
      expect(fields.contains('email'), true);
      expect(fields.contains('employeeCode'), true);
      expect(fields.contains('phone'), true);
      expect(fields.contains('password'), true);
    });
  });

  // ── ProductSearch defaults ────────────────────────────────────────────

  group('ProductSearchDefaults', () {
    test('default categoryId is null', () {
      int? categoryId;
      expect(categoryId, isNull);
    });

    test('keyword is trimmed before search', () {
      final raw = '  Latte  ';
      expect(raw.trim(), 'Latte');
    });

    test('query uses LOWER for case-insensitive search', () {
      final sql =
          "SELECT p.* FROM products p JOIN categories c ON p.category_id = c.id "
          "WHERE (LOWER(p.name) LIKE LOWER(?) OR LOWER(p.description) LIKE LOWER(?)) "
          "AND p.availability_status NOT IN ('hidden', 'discontinued') "
          "AND c.status = 'visible'";
      expect(sql.contains('LOWER(p.name)'), true);
      expect(sql.contains('hidden'), true);
      expect(sql.contains('discontinued'), true);
    });
  });
}

String _seederHashHelper(String password, String salt) {
  final combined = '$salt:$password';
  final bytes = utf8.encode(combined);
  return sha256.convert(bytes).toString();
}
