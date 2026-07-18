import 'package:sqflite/sqflite.dart';
import '../../core/database/app_database.dart';
import '../models/campaign_model.dart';

class CampaignRepository {
  final AppDatabase _db = AppDatabase.instance;

  Future<List<Map<String, dynamic>>> getCampaigns({
    String? keyword,
    String? status,
  }) async {
    final db = await _db.db;
    final conds = <String>[];
    final args = <dynamic>[];
    if (status != null && status != 'all') {
      conds.add('c.status = ?');
      args.add(status);
    }
    if (keyword != null && keyword.trim().isNotEmpty) {
      final k = '%${keyword.trim()}%';
      conds.add('(c.name LIKE ? OR c.title LIKE ?)');
      args.addAll([k, k]);
    }
    final where = conds.isEmpty ? '' : 'WHERE ${conds.join(' AND ')}';
    return await db.rawQuery('''
      SELECT c.*, e.full_name as creator_name,
        (SELECT COUNT(*) FROM campaign_recipients cr WHERE cr.campaign_id = c.id AND cr.delivery_status = 'delivered') as delivered_count,
        (SELECT COUNT(*) FROM campaign_recipients cr WHERE cr.campaign_id = c.id) as total_count
      FROM campaigns c
      LEFT JOIN employees e ON c.created_by_employee_id = e.id
      $where ORDER BY c.created_at DESC
    ''', args);
  }

  Future<CampaignModel?> getById(int id) async {
    final db = await _db.db;
    final rows = await db.query(
      'campaigns',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return CampaignModel.fromMap(rows.first);
  }

  Future<int> create(CampaignModel c) async {
    final db = await _db.db;
    return await db.insert('campaigns', c.toMap());
  }

  Future<void> update(CampaignModel c) async {
    final db = await _db.db;
    await db.update('campaigns', c.toMap(), where: 'id = ?', whereArgs: [c.id]);
  }

  Future<Set<int>> getDeliveredCustomerIds(int campaignId) async {
    final db = await _db.db;
    final rows = await db.rawQuery(
      'SELECT customer_id FROM campaign_recipients WHERE campaign_id = ? AND delivery_status = ?',
      [campaignId, 'delivered'],
    );
    return rows.map((r) => r['customer_id'] as int).toSet();
  }

  Future<List<int>> getEligibleCustomers(String audience) async {
    final db = await _db.db;
    if (audience == 'active_customers') {
      final rows = await db.rawQuery(
        "SELECT id FROM customers WHERE status = 'active'",
      );
      return rows.map((r) => r['id'] as int).toList();
    }
    final rows = await db.rawQuery(
      "SELECT id FROM customers WHERE status != 'disabled'",
    );
    return rows.map((r) => r['id'] as int).toList();
  }

  Future<void> insertRecipients(
    int campaignId,
    List<int> customerIds, {
    required Transaction txn,
  }) async {
    final now = DateTime.now().toUtc().toIso8601String();
    for (final cid in customerIds) {
      await txn.insert('campaign_recipients', {
        'campaign_id': campaignId,
        'customer_id': cid,
        'delivery_status': 'pending',
        'created_at': now,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
  }

  Future<void> deliverRecipient(
    int recipientId,
    int notificationId, {
    required Transaction txn,
  }) async {
    final now = DateTime.now().toUtc().toIso8601String();
    await txn.update(
      'campaign_recipients',
      {
        'notification_id': notificationId,
        'delivery_status': 'delivered',
        'delivered_at': now,
      },
      where: 'id = ?',
      whereArgs: [recipientId],
    );
  }

  Future<int> getDeliveredCount(int campaignId) async {
    final db = await _db.db;
    final c = Sqflite.firstIntValue(
      await db.rawQuery(
        "SELECT COUNT(*) FROM campaign_recipients WHERE campaign_id = ? AND delivery_status = 'delivered'",
        [campaignId],
      ),
    );
    return c ?? 0;
  }

  Future<List<Map<String, dynamic>>> getDueCampaigns() async {
    final db = await _db.db;
    final now = DateTime.now().toUtc().toIso8601String();
    return await db.rawQuery(
      "SELECT * FROM campaigns WHERE status = 'scheduled' AND channel = 'in_app' AND scheduled_at <= ?",
      [now],
    );
  }
}
