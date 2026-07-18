import 'package:sqflite/sqflite.dart';
import '../../core/database/app_database.dart';

class StaffReportRepository {
  final AppDatabase _db = AppDatabase.instance;

  // ── Revenue ────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> getRevenue({
    DateTime? start,
    DateTime? end,
  }) async {
    final db = await _db.db;
    final s = (start ?? _today()).toUtc().toIso8601String();
    final e = (end ?? DateTime.now().toUtc().add(const Duration(days: 1)))
        .toUtc()
        .toIso8601String();

    final row = await db.rawQuery(
      '''
      SELECT
        COALESCE(SUM(total_amount), 0) as total_revenue,
        COUNT(*) as completed_count
      FROM orders
      WHERE order_status = 'completed'
        AND (payment_status = 'paid')
        AND completed_at >= ? AND completed_at < ?
    ''',
      [s, e],
    );
    final r = row.first;
    final totalRevenue = (r['total_revenue'] as int?) ?? 0;
    final count = (r['completed_count'] as int?) ?? 0;
    final avgOrder = count == 0 ? 0 : (totalRevenue / count).round();

    // Daily breakdown
    final daily = await db.rawQuery(
      '''
      SELECT DATE(completed_at) as day, SUM(total_amount) as rev, COUNT(*) as cnt
      FROM orders
      WHERE order_status = 'completed' AND (payment_status = 'paid')
        AND completed_at >= ? AND completed_at < ?
      GROUP BY day ORDER BY day ASC
    ''',
      [s, e],
    );

    // Top products
    final top = await db.rawQuery(
      '''
      SELECT oi.product_name, SUM(oi.quantity) as qty, SUM(oi.final_unit_price * oi.quantity) as rev
      FROM order_items oi
      JOIN orders o ON oi.order_id = o.id
      WHERE o.order_status = 'completed' AND o.payment_status = 'paid'
        AND o.completed_at >= ? AND o.completed_at < ?
      GROUP BY oi.product_name ORDER BY rev DESC LIMIT 10
    ''',
      [s, e],
    );

    // Payment method breakdown
    final payments = await db.rawQuery(
      '''
      SELECT o.payment_method, COUNT(*) as cnt, SUM(o.total_amount) as rev
      FROM orders o
      WHERE o.order_status = 'completed' AND o.payment_status = 'paid'
        AND o.completed_at >= ? AND o.completed_at < ?
      GROUP BY o.payment_method
    ''',
      [s, e],
    );

    return {
      'totalRevenue': totalRevenue,
      'completedCount': count,
      'avgOrder': avgOrder,
      'daily': daily
          .map(
            (d) => {
              'day': d['day'],
              'rev': d['rev'] as int,
              'cnt': d['cnt'] as int,
            },
          )
          .toList(),
      'topProducts': top
          .map(
            (t) => {
              'name': t['product_name'],
              'qty': t['qty'] as int,
              'rev': t['rev'] as int,
            },
          )
          .toList(),
      'paymentMethods': payments
          .map(
            (p) => {
              'method': p['payment_method'],
              'cnt': p['cnt'] as int,
              'rev': p['rev'] as int,
            },
          )
          .toList(),
    };
  }

  Future<Map<String, int>> getKpi() async {
    final db = await _db.db;
    final pending =
        Sqflite.firstIntValue(
          await db.rawQuery(
            "SELECT COUNT(*) FROM orders WHERE order_status IN ('pending_confirmation','confirmed')",
          ),
        ) ??
        0;
    final preparing =
        Sqflite.firstIntValue(
          await db.rawQuery(
            "SELECT COUNT(*) FROM orders WHERE order_status IN ('preparing','ready')",
          ),
        ) ??
        0;
    final delivering =
        Sqflite.firstIntValue(
          await db.rawQuery(
            "SELECT COUNT(*) FROM orders WHERE order_status = 'delivering'",
          ),
        ) ??
        0;
    final today =
        Sqflite.firstIntValue(
          await db.rawQuery(
            "SELECT COALESCE(SUM(total_amount), 0) FROM orders WHERE order_status = 'completed' AND payment_status = 'paid' AND completed_at LIKE ?",
            ['${DateTime.now().toUtc().toIso8601String().substring(0, 10)}%'],
          ),
        ) ??
        0;
    return {
      'pending': pending,
      'preparing': preparing,
      'delivering': delivering,
      'todayRevenue': today,
    };
  }

  DateTime _today() {
    final now = DateTime.now().toUtc();
    return DateTime.utc(now.year, now.month, now.day);
  }

  Future<int> getTodayCompletedCount() async {
    final db = await _db.db;
    final today = _today().toUtc().toIso8601String().substring(0, 10);
    final c = Sqflite.firstIntValue(
      await db.rawQuery(
        "SELECT COUNT(*) FROM orders WHERE order_status = 'completed' AND payment_status = 'paid' AND completed_at LIKE ?",
        ['$today%'],
      ),
    );
    return c ?? 0;
  }

  Future<int> getTodayRevenue() async {
    final db = await _db.db;
    final today = _today().toUtc().toIso8601String().substring(0, 10);
    final r = Sqflite.firstIntValue(
      await db.rawQuery(
        "SELECT COALESCE(SUM(total_amount), 0) FROM orders WHERE order_status = 'completed' AND payment_status = 'paid' AND completed_at LIKE ?",
        ['$today%'],
      ),
    );
    return r ?? 0;
  }

  Future<int> getTodayOrderCount() async {
    final db = await _db.db;
    final today = _today().toUtc().toIso8601String().substring(0, 10);
    final c = Sqflite.firstIntValue(
      await db.rawQuery("SELECT COUNT(*) FROM orders WHERE created_at LIKE ?", [
        '$today%',
      ]),
    );
    return c ?? 0;
  }
}
