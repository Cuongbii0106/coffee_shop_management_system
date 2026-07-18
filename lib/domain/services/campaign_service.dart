import 'package:sqflite/sqflite.dart';
import '../../core/database/app_database.dart';
import '../../data/models/audit_log_model.dart';
import '../../data/models/campaign_model.dart';
import '../../data/repositories/campaign_repository.dart';
import '../../data/repositories/employee_repository.dart';

class CampaignService {
  final AppDatabase _db = AppDatabase.instance;
  final EmployeeRepository _employeeRepo = EmployeeRepository();
  final CampaignRepository _campaignRepo = CampaignRepository();

  Future<void> _authorize(int employeeId) async {
    final e = await _employeeRepo.findById(employeeId);
    if (e == null || !e.isActive || !e.isAdmin)
      throw Exception('Access Denied.');
  }

  String _now() => DateTime.now().toUtc().toIso8601String();

  Future<void> _audit(
    int eid,
    String action,
    int? entityId,
    String? details,
    Transaction txn,
  ) async {
    await txn.insert('audit_logs', {
      'employee_id': eid,
      'action': action,
      'entity_type': 'campaign',
      'entity_id': entityId,
      'details': details,
      'created_at': _now(),
    });
  }

  Future<int> createCampaign({
    required int adminId,
    required String name,
    required String title,
    required String message,
    required String channel,
    required String audience,
    String? scheduledAt,
    bool sendNow = false,
  }) async {
    await _authorize(adminId);
    final n = name.trim();
    if (n.isEmpty) throw Exception('Campaign name is required.');
    if (title.trim().isEmpty) throw Exception('Title is required.');
    if (message.trim().isEmpty) throw Exception('Message is required.');
    if (channel != CampaignChannel.inApp)
      throw Exception('Only in-app channel is supported in local demo.');
    if (audience != CampaignAudience.allCustomers &&
        audience != CampaignAudience.activeCustomers) {
      throw Exception('Invalid audience.');
    }
    if (sendNow && scheduledAt != null)
      throw Exception('Cannot both send now and schedule.');
    final status = sendNow
        ? CampaignStatus.sent
        : (scheduledAt != null
              ? CampaignStatus.scheduled
              : CampaignStatus.draft);
    final db = await _db.db;
    return await db.transaction((txn) async {
      final now = _now();
      final id = await txn.insert('campaigns', {
        'name': n,
        'title': title.trim(),
        'message': message.trim(),
        'channel': channel,
        'audience': audience,
        'status': status,
        'scheduled_at': scheduledAt,
        'created_by_employee_id': adminId,
        'created_at': now,
        'updated_at': now,
      });
      await _audit(
        adminId,
        AuditLogAction.campaignCreated,
        id,
        'Name: $n',
        txn,
      );
      if (sendNow) {
        await _doSend(adminId, id, audience, txn);
      }
      return id;
    });
  }

  Future<void> updateCampaign({
    required int adminId,
    required int campaignId,
    required String name,
    required String title,
    required String message,
    required String channel,
    required String audience,
  }) async {
    await _authorize(adminId);
    final camp = await _campaignRepo.getById(campaignId);
    if (camp == null) throw Exception('Campaign not found.');
    if (!camp.isEditable)
      throw Exception('Only draft or scheduled campaigns can be edited.');
    final n = name.trim();
    if (n.isEmpty) throw Exception('Campaign name is required.');
    if (title.trim().isEmpty) throw Exception('Title is required.');
    if (message.trim().isEmpty) throw Exception('Message is required.');
    final db = await _db.db;
    await db.transaction((txn) async {
      final now = _now();
      await txn.update(
        'campaigns',
        {
          'name': n,
          'title': title.trim(),
          'message': message.trim(),
          'channel': channel,
          'audience': audience,
          'updated_at': now,
        },
        where: 'id = ?',
        whereArgs: [campaignId],
      );
      await _audit(
        adminId,
        AuditLogAction.campaignUpdated,
        campaignId,
        'Name: $n',
        txn,
      );
    });
  }

  Future<void> sendCampaign({
    required int adminId,
    required int campaignId,
  }) async {
    await _authorize(adminId);
    final camp = await _campaignRepo.getById(campaignId);
    if (camp == null) throw Exception('Campaign not found.');
    if (camp.status == CampaignStatus.sent ||
        camp.status == CampaignStatus.cancelled) {
      throw Exception('Campaign already sent or cancelled.');
    }
    if (camp.channel != CampaignChannel.inApp) {
      throw Exception('Only in-app channel is supported.');
    }
    final db = await _db.db;
    await db.transaction((txn) async {
      await _doSend(adminId, campaignId, camp.audience, txn);
    });
  }

  Future<void> _doSend(
    int adminId,
    int campaignId,
    String audience,
    Transaction txn,
  ) async {
    // Load eligible + already delivered inside transaction for atomicity
    final now = _now();
    final customers = await _campaignRepo.getEligibleCustomers(audience);
    final alreadyDelivered = Set<int>.from(
      (await txn.query(
        'campaign_recipients',
        columns: ['customer_id'],
        where: 'campaign_id = ? AND delivery_status = ?',
        whereArgs: [campaignId, 'delivered'],
      )).map((r) => r['customer_id'] as int),
    );
    int sentCount = 0;
    for (final cid in customers) {
      if (alreadyDelivered.contains(cid)) continue;
      // Attempt insert; if UNIQUE violation occurs silently, recipientId <= 0
      final recipientId = await txn.insert('campaign_recipients', {
        'campaign_id': campaignId,
        'customer_id': cid,
        'delivery_status': 'pending',
        'created_at': now,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
      if (recipientId > 0) {
        final nid = await txn.insert('notifications', {
          'customer_id': cid,
          'order_id': null,
          'title': _loadCampaignTitle(txn, campaignId),
          'message': _loadCampaignMessage(txn, campaignId),
          'type': 'campaign',
          'is_read': 0,
          'created_at': now,
        });
        await txn.update(
          'campaign_recipients',
          {
            'notification_id': nid,
            'delivery_status': 'delivered',
            'delivered_at': now,
          },
          where: 'id = ?',
          whereArgs: [recipientId],
        );
        sentCount++;
      }
    }
    await txn.update(
      'campaigns',
      {'status': CampaignStatus.sent, 'sent_at': now, 'updated_at': now},
      where: 'id = ?',
      whereArgs: [campaignId],
    );
    await _audit(
      adminId,
      AuditLogAction.campaignSent,
      campaignId,
      'Recipients: $sentCount',
      txn,
    );
  }

  Future<String> _loadCampaignTitle(Transaction txn, int id) async {
    final rows = await txn.query(
      'campaigns',
      columns: ['title'],
      where: 'id = ?',
      whereArgs: [id],
    );
    return rows.first['title'] as String;
  }

  Future<String> _loadCampaignMessage(Transaction txn, int id) async {
    final rows = await txn.query(
      'campaigns',
      columns: ['message'],
      where: 'id = ?',
      whereArgs: [id],
    );
    return rows.first['message'] as String;
  }

  Future<void> scheduleCampaign({
    required int adminId,
    required int campaignId,
    required DateTime at,
  }) async {
    await _authorize(adminId);
    if (at.isBefore(DateTime.now().toUtc()))
      throw Exception('Scheduled time must be in the future.');
    final camp = await _campaignRepo.getById(campaignId);
    if (camp == null || !camp.isEditable)
      throw Exception('Cannot schedule this campaign.');
    final db = await _db.db;
    await db.transaction((txn) async {
      await txn.update(
        'campaigns',
        {
          'status': CampaignStatus.scheduled,
          'scheduled_at': at.toUtc().toIso8601String(),
          'updated_at': _now(),
        },
        where: 'id = ?',
        whereArgs: [campaignId],
      );
      await _audit(
        adminId,
        AuditLogAction.campaignScheduled,
        campaignId,
        'At: ${at.toIso8601String()}',
        txn,
      );
    });
  }

  Future<void> cancelCampaign({
    required int adminId,
    required int campaignId,
  }) async {
    await _authorize(adminId);
    final camp = await _campaignRepo.getById(campaignId);
    if (camp == null ||
        camp.status == CampaignStatus.sent ||
        camp.status == CampaignStatus.cancelled) {
      throw Exception('Cannot cancel this campaign.');
    }
    final db = await _db.db;
    await db.transaction((txn) async {
      await txn.update(
        'campaigns',
        {
          'status': CampaignStatus.cancelled,
          'cancelled_at': _now(),
          'updated_at': _now(),
        },
        where: 'id = ?',
        whereArgs: [campaignId],
      );
      await _audit(
        adminId,
        AuditLogAction.campaignCancelled,
        campaignId,
        null,
        txn,
      );
    });
  }

  Future<void> processDueCampaigns() async {
    final due = await _campaignRepo.getDueCampaigns();
    for (final d in due) {
      try {
        final db = await _db.db;
        await db.transaction((txn) async {
          final customers = await _campaignRepo.getEligibleCustomers(
            d['audience'] as String,
          );
          final already = await _campaignRepo.getDeliveredCustomerIds(
            d['id'] as int,
          );
          final toSend = customers.where((c) => !already.contains(c)).toList();
          final now = _now();
          for (final cid in toSend) {
            final rid = await txn.insert('campaign_recipients', {
              'campaign_id': d['id'],
              'customer_id': cid,
              'delivery_status': 'pending',
              'created_at': now,
            }, conflictAlgorithm: ConflictAlgorithm.ignore);
            if (rid > 0) {
              final nid = await txn.insert('notifications', {
                'customer_id': cid,
                'order_id': null,
                'title': d['title'],
                'message': d['message'],
                'type': 'campaign',
                'is_read': 0,
                'created_at': now,
              });
              await txn.update(
                'campaign_recipients',
                {
                  'notification_id': nid,
                  'delivery_status': 'delivered',
                  'delivered_at': now,
                },
                where: 'id = ?',
                whereArgs: [rid],
              );
            }
          }
          await txn.update(
            'campaigns',
            {'status': 'sent', 'sent_at': now, 'updated_at': now},
            where: 'id = ?',
            whereArgs: [d['id']],
          );
        });
      } catch (_) {
        /* individual campaign failure doesn't affect others */
      }
    }
  }
}
