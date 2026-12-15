
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

class AppDatabase {
  Database? _db;

  Database get db {
    final value = _db;
    if (value == null) {
      throw StateError('Database is not opened');
    }
    return value;
  }

  Future<void> open() async {
    final path = p.join(
      await getDatabasesPath(),
      'freshmart_pos.db',
    );

    _db = await openDatabase(
      path,
      version: 2,

      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE categories(
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL UNIQUE,
            created_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE products(
            id TEXT PRIMARY KEY,
            barcode TEXT,
            name TEXT NOT NULL,
            category TEXT NOT NULL,
            category_id TEXT,
            unit_price REAL NOT NULL,
            unit TEXT NOT NULL DEFAULT 'each',
            is_weighted INTEGER NOT NULL DEFAULT 0,
            plu_code TEXT,
            stock_qty REAL NOT NULL DEFAULT 0,
            FOREIGN KEY(category_id) REFERENCES categories(id)
          )
        ''');

        await db.execute('''
          CREATE TABLE orders(
            id TEXT PRIMARY KEY,
            total REAL NOT NULL,
            payment_status TEXT NOT NULL,
            created_at TEXT NOT NULL,
            sync_status TEXT NOT NULL DEFAULT 'pending'
          )
        ''');

        await db.execute('''
          CREATE TABLE order_items(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            order_id TEXT NOT NULL,
            product_id TEXT NOT NULL,
            product_name TEXT NOT NULL,
            quantity REAL NOT NULL,
            unit_price REAL NOT NULL,
            line_total REAL NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE sync_outbox(
            id TEXT PRIMARY KEY,
            entity TEXT NOT NULL,
            payload TEXT NOT NULL,
            created_at TEXT NOT NULL,
            attempts INTEGER NOT NULL DEFAULT 0
          )
        ''');

        await db.execute('''
          CREATE TABLE inventory_batches(
            id TEXT PRIMARY KEY,
            product_id TEXT NOT NULL,
            batch_code TEXT NOT NULL,
            quantity REAL NOT NULL,
            expiry_date TEXT NOT NULL,
            cost_price REAL NOT NULL
          )
        ''');
      },

      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE categories(
              id TEXT PRIMARY KEY,
              name TEXT NOT NULL UNIQUE,
              created_at TEXT NOT NULL
            )
          ''');

          await db.execute(
            'ALTER TABLE products ADD COLUMN category_id TEXT',
          );

          final oldCategories = await db.rawQuery(
            'SELECT DISTINCT category FROM products',
          );

          const uuid = Uuid();

          for (final row in oldCategories) {
            final categoryName = row['category'] as String;
            final categoryId = uuid.v4();

            await db.insert('categories', {
              'id': categoryId,
              'name': categoryName,
              'created_at': DateTime.now().toIso8601String(),
            });

            await db.update(
              'products',
              {'category_id': categoryId},
              where: 'category = ?',
              whereArgs: [categoryName],
            );
          }
        }
      },
    );
  }
}
