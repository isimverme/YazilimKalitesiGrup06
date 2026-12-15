import '../../../core/errors/app_exception.dart';
import '../../../core/validators/app_validators.dart';
import '../../../data/db/database_helper.dart';
import '../../../data/db/user_access.dart';
import '../../../data/models/stock_movement_model.dart';

class MovementEntry {
  const MovementEntry({
    required this.movement,
    required this.productName,
    required this.sku,
    required this.categoryName,
    required this.username,
  });

  final StockMovementModel movement;
  final String productName;
  final String sku;
  final String categoryName;
  final String username;
}

class StockRepository {
  StockRepository(this._database);

  final DatabaseHelper _database;

  Future<StockMovementModel> recordMovement({
    required int userId,
    required int productId,
    required String type,
    required int amount,
    String? note,
  }) async {
    final trimmedNote = note?.trim();
    final isAdjustment = type == StockMovementModel.typeAdjust;
    if (isAdjustment) {
      final error = AppValidators.validateStock(amount.toString());
      if (error != null) throw ValidationException(error);
      if (trimmedNote == null || trimmedNote.isEmpty) {
        throw const ValidationException(
          'Sayım düzeltmesi için açıklama zorunludur.',
        );
      }
    } else {
      if (type != StockMovementModel.typeIn &&
          type != StockMovementModel.typeOut) {
        throw const ValidationException('Geçersiz stok işlem türü.');
      }
      final error = AppValidators.validateStockMovementQuantity(
        amount.toString(),
      );
      if (error != null) throw ValidationException(error);
    }

    final db = await _database.database;
    return db.transaction((txn) async {
      await requireUserAccess(txn, userId, adminOnly: isAdjustment);
      final products = await txn.query(
        DatabaseHelper.tableProducts,
        columns: ['current_stock'],
        where: 'id = ? AND is_deleted = 0',
        whereArgs: [productId],
      );
      if (products.isEmpty) throw const ProductNotFoundException();

      final previous = products.single['current_stock'] as int;
      final next = switch (type) {
        StockMovementModel.typeIn
            when amount <= AppValidators.stockMax - previous =>
          previous + amount,
        StockMovementModel.typeIn => throw const ValidationException(
          'Mevcut stok en fazla ${AppValidators.stockMax} olabilir.',
        ),
        StockMovementModel.typeOut when amount <= previous => previous - amount,
        StockMovementModel.typeOut => throw const ValidationException(
          'Çıkış miktarı mevcut stoktan fazla olamaz.',
        ),
        _ => amount,
      };

      final movement = StockMovementModel(
        productId: productId,
        userId: userId,
        type: type,
        quantity: (next - previous).abs(),
        previousStock: previous,
        newStock: next,
        note: trimmedNote?.isNotEmpty == true ? trimmedNote : null,
        createdAt: DateTime.now(),
      );
      await txn.update(
        DatabaseHelper.tableProducts,
        {'current_stock': next},
        where: 'id = ?',
        whereArgs: [productId],
      );
      final id = await txn.insert(
        DatabaseHelper.tableStockMovements,
        movement.toMap(),
      );
      return movement.copyWith(id: id);
    });
  }

  Future<List<MovementEntry>> getMovements({
    int? productId,
    int? categoryId,
    String? type,
    DateTime? start,
    DateTime? endExclusive,
    int? limit,
  }) async {
    final db = await _database.database;
    final conditions = [
      if (productId != null) 'm.product_id = ?',
      if (categoryId != null) 'p.category_id = ?',
      if (type != null) 'm.type = ?',
      if (start != null) 'm.created_at >= ?',
      if (endExclusive != null) 'm.created_at < ?',
    ];
    final rows = await db.rawQuery(
      '''
      SELECT m.*, p.name AS product_name, p.sku, c.name AS category_name, u.username
      FROM ${DatabaseHelper.tableStockMovements} m
      JOIN ${DatabaseHelper.tableProducts} p ON p.id = m.product_id
      JOIN ${DatabaseHelper.tableCategories} c ON c.id = p.category_id
      JOIN ${DatabaseHelper.tableUsers} u ON u.id = m.user_id
      ${conditions.isEmpty ? '' : 'WHERE ${conditions.join(' AND ')}'}
      ORDER BY m.created_at DESC, m.id DESC
      ${limit == null ? '' : 'LIMIT ?'}
      ''',
      [
        ?productId,
        ?categoryId,
        ?type,
        ?start?.toIso8601String(),
        ?endExclusive?.toIso8601String(),
        ?limit,
      ],
    );
    return rows
        .map(
          (row) => MovementEntry(
            movement: StockMovementModel.fromMap(row),
            productName: row['product_name'] as String,
            sku: row['sku'] as String,
            categoryName: row['category_name'] as String,
            username: row['username'] as String,
          ),
        )
        .toList();
  }
}
