import 'package:flutter_test/flutter_test.dart';
import 'package:coffee_shop_management_system/core/security/password_hasher.dart';
import 'package:coffee_shop_management_system/core/auth/fixed_role_permissions.dart';
import 'package:coffee_shop_management_system/data/models/promotion_model.dart';
import 'package:coffee_shop_management_system/data/models/campaign_model.dart';
import 'package:coffee_shop_management_system/core/utils/formatters.dart';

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
        discountValue: 50000, // 50k
        startAt: '2020-01-01T00:00:00Z',
        endAt: '2030-01-01T00:00:00Z',
      );
      expect(promo.calculateDiscount(30000), 30000); // only has 30k
      expect(promo.calculateDiscount(100000), 50000); // normal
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
      expect(promo.calculateDiscount(100000), 20000); // 20% of 100k = 20k
      expect(promo.calculateDiscount(500000), 30000); // 20% = 100k but max 30k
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
      expect(perms.any((p) => p.contains('Browse')), true);
      expect(perms.any((p) => p.contains('Place orders')), true);
    });

    test('staff has expected permissions', () {
      final perms = FixedRolePermissions.forRole('staff');
      expect(perms.any((p) => p.contains('Process orders')), true);
    });

    test('admin has expected permissions', () {
      final perms = FixedRolePermissions.forRole('admin');
      expect(perms.any((p) => p.contains('Manage employee')), true);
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
}
