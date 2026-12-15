import 'package:sqflite/sqflite.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/utils/app_formatters.dart';
import '../../../core/validators/app_validators.dart';
import '../../../data/db/database_helper.dart';
import '../../../data/models/category_model.dart';
import '../../../data/models/product_model.dart';
import '../../../data/models/supplier_model.dart';

/// Ürün silme işleminin sonucunu belirtir.
enum ProductDeleteResult {
  /// Ürüne ait stok hareketi bulunduğu için mantıksal olarak pasife alındı (`is_deleted = 1`).
  softDeleted,

  /// Ürüne ait stok hareketi bulunmadığı için veritabanından fiziksel olarak silindi.
  hardDeleted,
}

/// Ürünler, kategoriler ve tedarikçiler için SQLite veri erişim katmanı.
class ProductRepository {
  ProductRepository({DatabaseHelper? databaseHelper, Database? database})
    : _databaseHelper = databaseHelper ?? DatabaseHelper.instance,
      _injectedDatabase = database;

  final DatabaseHelper _databaseHelper;
  final Database? _injectedDatabase;

  Future<Database> get _db async {
    if (_injectedDatabase != null) {
      return _injectedDatabase;
    }
    return _databaseHelper.database;
  }

  /// Yalnızca aktif (`is_deleted = 0`) ürünleri kategori ve tedarikçi adlarıyla
  /// birlikte (`LEFT JOIN`) getirir.
  ///
  /// İsim/SKU araması (büyük/küçük harf duyarsız `LIKE`), kategori filtresi ve
  /// stok durumu filtresini destekler.
  Future<List<ProductModel>> getActiveProducts({
    String? searchQuery,
    int? categoryId,
    StockStatus? status,
  }) => _getActiveProducts(
    searchQuery: searchQuery,
    categoryId: categoryId,
    status: status,
  );

  Future<List<ProductModel>> getCriticalProducts() =>
      _getActiveProducts(belowStockThreshold: true);

  Future<List<ProductModel>> _getActiveProducts({
    String? searchQuery,
    int? categoryId,
    StockStatus? status,
    bool belowStockThreshold = false,
  }) async {
    final db = await _db;

    final whereClauses = <String>['p.is_deleted = 0'];
    if (belowStockThreshold) {
      whereClauses.add('p.current_stock <= p.min_stock_level');
    }
    final whereArgs = <Object?>[];

    final trimmedQuery = searchQuery?.trim();
    if (trimmedQuery != null && trimmedQuery.isNotEmpty) {
      final escapedAscii = _escapeLikePattern(trimmedQuery.toLowerCase());
      final escapedTurkish = _escapeLikePattern(
        AppFormatters.turkishLowerCase(trimmedQuery),
      );
      final asciiPattern = '%$escapedAscii%';
      final turkishPattern = '%$escapedTurkish%';
      whereClauses.add(
        '(${_sqlTurkishLower('p.name')} LIKE ? ESCAPE \'\\\' '
        'OR LOWER(p.name) LIKE ? ESCAPE \'\\\' '
        'OR LOWER(p.sku) LIKE ? ESCAPE \'\\\')',
      );
      whereArgs.add(turkishPattern);
      whereArgs.add(asciiPattern);
      whereArgs.add(asciiPattern);
    }

    if (categoryId != null) {
      whereClauses.add('p.category_id = ?');
      whereArgs.add(categoryId);
    }

    if (status != null) {
      switch (status) {
        case StockStatus.outOfStock:
          whereClauses.add('p.current_stock <= 0');
        case StockStatus.critical:
          whereClauses.add(
            'p.current_stock > 0 AND p.current_stock <= p.min_stock_level',
          );
        case StockStatus.normal:
          whereClauses.add(
            'p.current_stock > 0 AND p.current_stock > p.min_stock_level',
          );
      }
    }

    final sql =
        '''
      SELECT
        p.*,
        c.name AS category_name,
        s.name AS supplier_name
      FROM ${DatabaseHelper.tableProducts} p
      LEFT JOIN ${DatabaseHelper.tableCategories} c ON p.category_id = c.id
      LEFT JOIN ${DatabaseHelper.tableSuppliers} s ON p.supplier_id = s.id
      WHERE ${whereClauses.join(' AND ')}
      ORDER BY p.name COLLATE NOCASE ASC, p.id DESC
    ''';

    final rows = await db.rawQuery(sql, whereArgs);
    return rows.map(ProductModel.fromMap).toList();
  }

  /// Tekil aktif ürün detayını kategori ve tedarikçi adlarıyla birlikte getirir.
  Future<ProductModel?> getProductById(int id) async {
    final db = await _db;
    final rows = await db.rawQuery(
      '''
      SELECT
        p.*,
        c.name AS category_name,
        s.name AS supplier_name
      FROM ${DatabaseHelper.tableProducts} p
      LEFT JOIN ${DatabaseHelper.tableCategories} c ON p.category_id = c.id
      LEFT JOIN ${DatabaseHelper.tableSuppliers} s ON p.supplier_id = s.id
      WHERE p.id = ? AND p.is_deleted = 0
      LIMIT 1
      ''',
      <Object?>[id],
    );

    if (rows.isEmpty) {
      return null;
    }
    return ProductModel.fromMap(rows.first);
  }

  /// Verilen SKU kodunun tüm `products` tablosunda (silinmiş kayıtlar dahil)
  /// benzersiz olup olmadığını kontrol eder.
  Future<bool> isSkuUnique(String sku, {int? excludeProductId}) async {
    final db = await _db;
    final normalizedSku = AppValidators.normalizeSku(sku);

    final String query;
    final List<Object?> args;

    if (excludeProductId != null) {
      query =
          '''
        SELECT COUNT(*) AS cnt
        FROM ${DatabaseHelper.tableProducts}
        WHERE UPPER(sku) = ? AND id != ?
      ''';
      args = <Object?>[normalizedSku, excludeProductId];
    } else {
      query =
          '''
        SELECT COUNT(*) AS cnt
        FROM ${DatabaseHelper.tableProducts}
        WHERE UPPER(sku) = ?
      ''';
      args = <Object?>[normalizedSku];
    }

    final result = await db.rawQuery(query, args);
    final count = Sqflite.firstIntValue(result) ?? 0;
    return count == 0;
  }

  /// Yeni ürün ekler. Önce alan validasyonu ve SKU benzersizlik kontrolünü uygular.
  Future<int> insertProduct(ProductModel product) async {
    _validateProduct(product);

    final db = await _db;
    final normalizedSku = AppValidators.normalizeSku(product.sku);
    final normalizedProduct = product.copyWith(
      sku: normalizedSku,
      name: product.name.trim(),
    );

    final unique = await isSkuUnique(normalizedSku);
    if (!unique) {
      throw DuplicateSkuException(normalizedSku);
    }

    try {
      final map = normalizedProduct.toMap()..remove('id');
      return await db.insert(DatabaseHelper.tableProducts, map);
    } on DatabaseException catch (e) {
      if (_isUniqueSkuError(e)) {
        throw DuplicateSkuException(normalizedSku);
      }
      if (_isForeignKeyError(e)) {
        throw const ValidationException(
          'Seçilen kategori veya tedarikçi sistemde bulunamadı.',
        );
      }
      throw DatabaseOperationException(
        'Ürün eklenirken veritabanı hatası oluştu: ${e.toString()}',
      );
    }
  }

  /// Mevcut aktif ürünü kendi ID'sini hariç tutarak validasyon ve SKU kontrolüyle günceller.
  /// `created_at` ve `is_deleted` sütunları güncelleme sırasında korunur.
  /// [preserveStock] `true` ise `current_stock` sütunu da güncellenmez.
  Future<int> updateProduct(
    ProductModel product, {
    bool preserveStock = false,
  }) async {
    final productId = product.id;
    if (productId == null) {
      throw const ValidationException(
        'Güncellenecek ürünün kimliği (ID) belirtilmelidir.',
      );
    }
    _validateProduct(product);

    final db = await _db;
    final normalizedSku = AppValidators.normalizeSku(product.sku);
    final normalizedProduct = product.copyWith(
      sku: normalizedSku,
      name: product.name.trim(),
    );

    final unique = await isSkuUnique(
      normalizedSku,
      excludeProductId: productId,
    );
    if (!unique) {
      throw DuplicateSkuException(normalizedSku);
    }

    try {
      final map = normalizedProduct.toMap()
        ..remove('id')
        ..remove('created_at')
        ..remove('is_deleted');
      if (preserveStock) {
        map.remove('current_stock');
      }
      final updatedCount = await db.update(
        DatabaseHelper.tableProducts,
        map,
        where: 'id = ? AND is_deleted = 0',
        whereArgs: <Object?>[productId],
      );

      if (updatedCount == 0) {
        throw const ProductNotFoundException();
      }
      return updatedCount;
    } on DatabaseException catch (e) {
      if (_isUniqueSkuError(e)) {
        throw DuplicateSkuException(normalizedSku);
      }
      if (_isForeignKeyError(e)) {
        throw const ValidationException(
          'Seçilen kategori veya tedarikçi sistemde bulunamadı.',
        );
      }
      throw DatabaseOperationException(
        'Ürün güncellenirken veritabanı hatası oluştu: ${e.toString()}',
      );
    }
  }

  /// Soft-delete kuralına göre ürünü siler:
  /// - `stock_movements` tablosunda hareketi varsa `is_deleted = 1` olarak işaretler
  ///   ve [ProductDeleteResult.softDeleted] döndürür.
  /// - Hiç hareketi yoksa veritabanından fiziksel olarak siler ve
  ///   [ProductDeleteResult.hardDeleted] döndürür.
  Future<ProductDeleteResult> deleteProduct(int id) async {
    final db = await _db;

    return db.transaction<ProductDeleteResult>((txn) async {
      final existing = await txn.query(
        DatabaseHelper.tableProducts,
        columns: <String>['id'],
        where: 'id = ? AND is_deleted = 0',
        whereArgs: <Object?>[id],
        limit: 1,
      );

      if (existing.isEmpty) {
        throw const ProductNotFoundException();
      }

      final movementCountResult = await txn.rawQuery(
        '''
        SELECT COUNT(*) AS cnt
        FROM ${DatabaseHelper.tableStockMovements}
        WHERE product_id = ?
        ''',
        <Object?>[id],
      );
      final movementCount = Sqflite.firstIntValue(movementCountResult) ?? 0;

      if (movementCount > 0) {
        await txn.update(
          DatabaseHelper.tableProducts,
          <String, Object?>{'is_deleted': 1},
          where: 'id = ?',
          whereArgs: <Object?>[id],
        );
        return ProductDeleteResult.softDeleted;
      }

      await txn.delete(
        DatabaseHelper.tableProducts,
        where: 'id = ?',
        whereArgs: <Object?>[id],
      );
      return ProductDeleteResult.hardDeleted;
    });
  }

  /// Ürün ekleme/düzenleme ve filtreleme için tüm kategorileri döndürür.
  Future<List<CategoryModel>> getCategories() => _getCategories();

  Future<List<CategoryModel>> getReportCategories() =>
      _getCategories(includeArchived: true);

  Future<List<CategoryModel>> _getCategories({
    bool includeArchived = false,
  }) async {
    final db = await _db;
    final rows = await db.query(
      DatabaseHelper.tableCategories,
      where: includeArchived ? null : 'is_deleted = 0',
      orderBy: 'name COLLATE NOCASE ASC',
    );
    return rows.map(CategoryModel.fromMap).toList();
  }

  /// Ürün ekleme/düzenleme için tüm tedarikçileri döndürür.
  Future<List<SupplierModel>> getSuppliers() async {
    final db = await _db;
    final rows = await db.query(
      DatabaseHelper.tableSuppliers,
      where: 'is_deleted = 0',
      orderBy: 'name COLLATE NOCASE ASC',
    );
    return rows.map(SupplierModel.fromMap).toList();
  }

  static void _validateProduct(ProductModel product) {
    final nameError = AppValidators.validateProductName(product.name);
    if (nameError != null) {
      throw ValidationException(nameError);
    }

    final skuError = AppValidators.validateSku(product.sku);
    if (skuError != null) {
      throw ValidationException(skuError);
    }

    if (!product.unitPrice.isFinite ||
        product.unitPrice < AppValidators.unitPriceMin) {
      throw const ValidationException('Birim fiyat en az 0.01 olmalıdır.');
    }
    if (product.unitPrice > AppValidators.unitPriceMax) {
      throw const ValidationException(
        'Birim fiyat en fazla 999999.99 olmalıdır.',
      );
    }
    final scaledPrice = product.unitPrice * 100;
    if ((scaledPrice - scaledPrice.roundToDouble()).abs() > 1e-6) {
      throw const ValidationException(
        'Birim fiyat en fazla 2 ondalık basamak içerebilir.',
      );
    }

    final stockError = AppValidators.validateStock(
      product.currentStock.toString(),
    );
    if (stockError != null) {
      throw ValidationException(stockError);
    }

    final minStockError = AppValidators.validateMinStockLevel(
      product.minStockLevel.toString(),
    );
    if (minStockError != null) {
      throw ValidationException(minStockError);
    }
  }

  static String _sqlTurkishLower(String column) {
    return "LOWER(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE("
        "$column, 'İ', 'i'), 'I', 'ı'), 'Ş', 'ş'), 'Ğ', 'ğ'), 'Ü', 'ü'), 'Ö', 'ö'), 'Ç', 'ç'))";
  }

  static String _escapeLikePattern(String input) {
    return input
        .replaceAll(r'\', r'\\')
        .replaceAll('%', r'\%')
        .replaceAll('_', r'\_');
  }

  static bool _isUniqueSkuError(DatabaseException e) {
    final message = e.toString().toLowerCase();
    return e.isUniqueConstraintError() ||
        (message.contains('unique') && message.contains('sku'));
  }

  static bool _isForeignKeyError(DatabaseException e) {
    return e.toString().toLowerCase().contains('foreign key');
  }
}
