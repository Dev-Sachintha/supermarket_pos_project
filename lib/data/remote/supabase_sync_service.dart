import 'dart:convert';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../local/app_database.dart';

class SupabaseSyncService {
  SupabaseSyncService(this.database);
  final AppDatabase database;

  bool get configured {
    try {
      Supabase.instance.client;
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<int> syncPendingOrders() async {
    if (!configured) return 0;
    final client = Supabase.instance.client;
    final pending = await database.db.query(
      'sync_outbox', where: 'entity = ?', whereArgs: ['order'],
      orderBy: 'created_at', limit: 50,
    );
    var synced = 0;
    for (final row in pending) {
      final id = row['id'] as String;
      try {
        final payload = jsonDecode(row['payload'] as String) as Map<String, dynamic>;
        final items = (payload.remove('items') as List).cast<Map<String, dynamic>>();
        // Local-only sync_status is intentionally excluded from the cloud row.
        final cloudOrder = {
          'id': payload['id'],
          'total': payload['total'],
          'payment_status': payload['payment_status'],
          'created_at': payload['created_at'],
        };
        await client.from('pos_orders').upsert(cloudOrder);
        for (final item in items) {
          await client.from('pos_order_items').upsert({
            'order_id': id, ...item,
          });
        }
        await database.db.update('orders', {'sync_status':'synced'},
            where: 'id = ?', whereArgs: [id]);
        await database.db.delete('sync_outbox', where: 'id = ?', whereArgs: [id]);
        synced++;
      } catch (_) {
        await database.db.rawUpdate(
          'UPDATE sync_outbox SET attempts = attempts + 1 WHERE id = ?', [id]);
      }
    }
    return synced;
  }
}
