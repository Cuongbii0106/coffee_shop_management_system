import '../../core/database/app_database.dart';

/// Manages `recent_searches` table.
class RecentSearchRepository {
  final AppDatabase _db = AppDatabase.instance;

  Future<List<Map<String, dynamic>>> getRecentSearches(int customerId,
      {int limit = 10}) async {
    final db = await _db.db;
    return await db.query(
      'recent_searches',
      where: 'customer_id = ?',
      whereArgs: [customerId],
      orderBy: 'searched_at DESC',
      limit: limit,
    );
  }

  Future<void> addRecentSearch(int customerId, String keyword) async {
    final db = await _db.db;
    final trimmed = keyword.trim();
    if (trimmed.isEmpty) return;

    await db.transaction((txn) async {
      // Delete existing identical keyword for this customer
      await txn.delete(
        'recent_searches',
        where: 'customer_id = ? AND keyword = ?',
        whereArgs: [customerId, trimmed],
      );

      // Insert new
      await txn.insert('recent_searches', {
        'customer_id': customerId,
        'keyword': trimmed,
        'searched_at': DateTime.now().toUtc().toIso8601String(),
      });

      // Keep only the latest 10
      final all = await txn.query(
        'recent_searches',
        columns: ['id'],
        where: 'customer_id = ?',
        whereArgs: [customerId],
        orderBy: 'searched_at DESC',
      );
      if (all.length > 10) {
        final idsToDelete = all.skip(10).map((r) => r['id'] as int).toList();
        for (final id in idsToDelete) {
          await txn.delete('recent_searches',
              where: 'id = ?', whereArgs: [id]);
        }
      }
    });
  }

  Future<void> deleteRecentSearch(int customerId, int searchId) async {
    final db = await _db.db;
    await db.delete(
      'recent_searches',
      where: 'id = ? AND customer_id = ?',
      whereArgs: [searchId, customerId],
    );
  }

  Future<void> clearRecentSearches(int customerId) async {
    final db = await _db.db;
    await db.delete(
      'recent_searches',
      where: 'customer_id = ?',
      whereArgs: [customerId],
    );
  }
}
