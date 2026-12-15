import 'package:sqflite/sqflite.dart';

import '../../../data/db/database_helper.dart';
import '../../../data/db/user_access.dart';
import '../../../data/models/product_model.dart';
import '../../../data/models/stock_movement_model.dart';

class DemoRepository {
  DemoRepository(this._database);

  final DatabaseHelper _database;

  static const _categories = ['Kırtasiye', 'Ofis Donanımı', 'Paketleme'];
  static const _suppliers = ['Örnek Ofis Tedarik', 'Örnek Depo Market'];
  static const _products = [
    ('Tükenmez Kalem', 9.50, 48, 15),
    ('Kareli Defter', 29.90, 8, 10),
    ('A4 Fotokopi Kâğıdı', 155.0, 62, 15),
    ('Tahta Kalemi', 24.50, 0, 8),
    ('Yapışkan Not', 32.75, 27, 10),
    ('Kablosuz Fare', 389.90, 9, 4),
    ('USB Bellek 64 GB', 249.90, 4, 4),
    ('USB-C Kablo', 119.0, 33, 10),
    ('Masa Matı', 269.50, 11, 4),
    ('Dizüstü Standı', 729.90, 0, 3),
    ('Koli Bandı', 56.50, 12, 12),
    ('Küçük Kargo Kutusu', 17.90, 55, 20),
    ('Kraft Zarf', 8.25, 13, 15),
    ('Balonlu Ambalaj', 135.0, 22, 10),
    ('Kargo Etiketi', 84.50, 38, 12),
  ];

  Future<int> loadDemo(int userId) async {
    final db = await _database.database;
    return db.transaction((txn) async {
      await requireUserAccess(txn, userId, adminOnly: true);
      final existing = await txn.query(
        DatabaseHelper.tableProducts,
        columns: ['sku'],
        where: "sku LIKE 'DEMO-%'",
      );
      final existingSkus = existing.map((row) => row['sku'] as String).toSet();
      final indexes = [
        for (var index = 0; index < _products.length; index++)
          if (!existingSkus.contains(_sku(index))) index,
      ];
      if (indexes.isEmpty) return 0;

      final categoryIds = <int, int>{};
      final supplierIds = <int, int>{};
      final now = DateTime.now();
      for (final index in indexes) {
        final category = index ~/ 5;
        final supplier = index % _suppliers.length;
        final categoryId = categoryIds[category] ??= await _reference(
          txn,
          DatabaseHelper.tableCategories,
          _categories[category],
        );
        final supplierId = supplierIds[supplier] ??= await _reference(
          txn,
          DatabaseHelper.tableSuppliers,
          _suppliers[supplier],
        );
        final (name, price, stock, threshold) = _products[index];
        final outAt = DateTime(
          now.year,
          now.month,
          now.day - index % 7,
          now.hour,
          now.minute,
        );
        final inAt = outAt.subtract(const Duration(hours: 2));
        final productId = await txn.insert(
          DatabaseHelper.tableProducts,
          ProductModel(
            sku: _sku(index),
            name: name,
            categoryId: categoryId,
            supplierId: supplierId,
            unitPrice: price,
            currentStock: stock,
            minStockLevel: threshold,
            createdAt: inAt,
          ).toMap(),
        );
        for (final movement in [
          StockMovementModel(
            productId: productId,
            userId: userId,
            type: StockMovementModel.typeIn,
            quantity: stock + 3,
            previousStock: 0,
            newStock: stock + 3,
            createdAt: inAt,
          ),
          StockMovementModel(
            productId: productId,
            userId: userId,
            type: StockMovementModel.typeOut,
            quantity: 3,
            previousStock: stock + 3,
            newStock: stock,
            createdAt: outAt,
          ),
        ]) {
          await txn.insert(
            DatabaseHelper.tableStockMovements,
            movement.toMap(),
          );
        }
      }
      return indexes.length;
    });
  }

  Future<void> resetInventory(int userId) async {
    final db = await _database.database;
    await db.transaction((txn) async {
      await requireUserAccess(txn, userId, adminOnly: true);
      for (final table in [
        DatabaseHelper.tableStockMovements,
        DatabaseHelper.tableProducts,
        DatabaseHelper.tableSuppliers,
        DatabaseHelper.tableCategories,
      ]) {
        await txn.delete(table);
      }
    });
  }

  static Future<int> _reference(
    Transaction txn,
    String table,
    String name,
  ) async {
    final rows = await txn.query(
      table,
      columns: ['id', 'is_deleted'],
      where: 'name = ?',
      whereArgs: [name],
      orderBy: 'is_deleted ASC, id ASC',
      limit: 1,
    );
    if (rows.isEmpty) return txn.insert(table, {'name': name});
    final existing = rows.single;
    final id = existing['id'] as int;
    if (existing['is_deleted'] == 1) {
      await txn.update(
        table,
        {'is_deleted': 0},
        where: 'id = ?',
        whereArgs: [id],
      );
    }
    return id;
  }

  static String _sku(int index) =>
      'DEMO-${(index + 1).toString().padLeft(3, '0')}';
}
