
import 'dart:convert';
import 'package:uuid/uuid.dart';
import 'package:sqflite/sqflite.dart';
import '../../models/product.dart';
import '../../models/cart_line.dart';
import '../local/app_database.dart';

class PosRepository {
  PosRepository({required this.database});

  final AppDatabase database;
  final _uuid = const Uuid();

  Future<void> seedDemoProducts() async {
    final count = sqfliteCount(
      await database.db.rawQuery(
        'SELECT COUNT(*) AS c FROM products',
      ),
    );

    // Existing products are preserved.
    if (count > 0) return;

    final categoryNames = ['Dairy', 'Produce', 'Bakery'];
    final categoryIds = <String, String>{};

    // Create categories and obtain their IDs.
    for (final name in categoryNames) {
      final existing = await database.db.query(
        'categories',
        columns: ['id'],
        where: 'name = ?',
        whereArgs: [name],
        limit: 1,
      );

      if (existing.isNotEmpty) {
        categoryIds[name] = existing.first['id'] as String;
      } else {
        final id = _uuid.v4();

        await database.db.insert('categories', {
          'id': id,
          'name': name,
          'created_at': DateTime.now().toIso8601String(),
        });

        categoryIds[name] = id;
      }
    }

    final samples = [
      Product(
        id: 'P001',
        barcode: '479000100001',
        name: 'Organic Whole Milk 1L',
        category: 'Dairy',
        categoryId: categoryIds['Dairy'],
        unitPrice: 3.49,
        stockQty: 18,
      ),
      Product(
        id: 'P002',
        barcode: '479000100002',
        name: 'Organic Honeycrisp Apples',
        category: 'Produce',
        categoryId: categoryIds['Produce'],
        unitPrice: 2.99,
        unit: 'kg',
        isWeighted: true,
        pluCode: '4011',
        stockQty: 32,
      ),
      Product(
        id: 'P003',
        barcode: '479000100003',
        name: 'Artisan Sourdough Bread',
        category: 'Bakery',
        categoryId: categoryIds['Bakery'],
        unitPrice: 4.50,
        stockQty: 12,
      ),
      Product(
        id: 'P004',
        barcode: '479000100004',
        name: 'Cheddar Cheese Block 250g',
        category: 'Dairy',
        categoryId: categoryIds['Dairy'],
        unitPrice: 5.25,
        stockQty: 9,
      ),
      Product(
        id: 'P005',
        barcode: '479000100005',
        name: 'Almond Milk Unsweetened 1L',
        category: 'Dairy',
        categoryId: categoryIds['Dairy'],
        unitPrice: 3.89,
        stockQty: 5,
      ),
      Product(
        id: 'P006',
        barcode: '479000100006',
        name: 'Bananas',
        category: 'Produce',
        categoryId: categoryIds['Produce'],
        unitPrice: 2.49,
        unit: 'kg',
        isWeighted: true,
        pluCode: '4011',
        stockQty: 25,
      ),
    ];

    final batch = database.db.batch();

    for (final product in samples) {
      batch.insert(
        'products',
        product.toMap(),
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    await batch.commit(noResult: true);

    await database.db.insert('inventory_batches', {
      'id': 'B001',
      'product_id': 'P001',
      'batch_code': 'D-2409',
      'quantity': 18,
      'expiry_date': DateTime.now()
          .add(const Duration(hours: 20))
          .toIso8601String(),
      'cost_price': 2.10,
    });

    await database.db.insert('inventory_batches', {
      'id': 'B002',
      'product_id': 'P004',
      'batch_code': 'D-2411',
      'quantity': 9,
      'expiry_date': DateTime.now()
          .add(const Duration(days: 2))
          .toIso8601String(),
      'cost_price': 3.10,
    });
  }

  Future<List<Product>> getProducts() async {
    final rows = await database.db.query(
      'products',
      orderBy: 'name',
    );
    return rows.map(Product.fromMap).toList();
  }

  Future<List<Product>> searchProducts(String query) async {
    final rows = await database.db.query(
      'products',
      where: 'name LIKE ? OR barcode LIKE ? OR plu_code LIKE ?',
      whereArgs: ['%$query%', '%$query%', '%$query%'],
      orderBy: 'name',
    );

    return rows.map(Product.fromMap).toList();
  }

  Future<Product?> findByBarcode(String code) async {
    final rows = await database.db.query(
      'products',
      where: 'barcode = ? OR plu_code = ?',
      whereArgs: [code, code],
      limit: 1,
    );

    return rows.isEmpty ? null : Product.fromMap(rows.first);
  }

  Future<String> saveOrder(
    List<CartLine> lines,
    double total,
    String paymentMethod,
  ) async {
    final id = _uuid.v4();
    final now = DateTime.now().toUtc().toIso8601String();

    final order = {
      'id': id,
      'total': total,
      'payment_status': paymentMethod,
      'created_at': now,
      'sync_status': 'pending',
    };

    final payload = <String, Object?>{
      ...order,
      'items': lines.map((line) => {
        'product_id': line.product.id,
        'product_name': line.product.name,
        'quantity': line.quantity,
        'unit_price': line.product.unitPrice,
        'line_total': line.total,
      }).toList(),
    };

    await database.db.transaction((txn) async {
      await txn.insert('orders', order);

      for (final line in lines) {
        await txn.insert('order_items', {
          'order_id': id,
          'product_id': line.product.id,
          'product_name': line.product.name,
          'quantity': line.quantity,
          'unit_price': line.product.unitPrice,
          'line_total': line.total,
        });

        await txn.rawUpdate(
          'UPDATE products SET stock_qty = MAX(0, stock_qty - ?) WHERE id = ?',
          [line.quantity, line.product.id],
        );
      }

      await txn.insert('sync_outbox', {
        'id': id,
        'entity': 'order',
        'payload': jsonEncode(payload),
        'created_at': now,
        'attempts': 0,
      });
    });

    return id;
  }

  Future<List<Map<String, Object?>>> getInventoryBatches() =>
      database.db.rawQuery('''
        SELECT b.*, p.name AS product_name, p.unit
        FROM inventory_batches b
        JOIN products p ON p.id = b.product_id
        ORDER BY b.expiry_date ASC
      ''');

  Future<Map<String, double>> getDashboardStats() async {
    final sales = await database.db.rawQuery(
      "SELECT COALESCE(SUM(total),0) AS v FROM orders WHERE date(created_at)=date('now','localtime')",
    );

    final low = await database.db.rawQuery(
      'SELECT COUNT(*) AS c FROM products WHERE stock_qty <= 8',
    );

    final expiring = await database.db.rawQuery(
      "SELECT COUNT(*) AS c FROM inventory_batches WHERE datetime(expiry_date) <= datetime('now','+48 hours')",
    );

    return {
      'sales': (sales.first['v'] as num).toDouble(),
      'lowStock': (low.first['c'] as num).toDouble(),
      'expiring': (expiring.first['c'] as num).toDouble(),
    };
  }
}

int sqfliteCount(List<Map<String, Object?>> rows) =>
    (rows.first['c'] as num).toInt();
