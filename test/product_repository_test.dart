import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:stok_takip/core/errors/app_exception.dart';
import 'package:stok_takip/data/db/database_helper.dart';
import 'package:stok_takip/data/models/category_model.dart';
import 'package:stok_takip/data/models/product_model.dart';
import 'package:stok_takip/data/models/stock_movement_model.dart';
import 'package:stok_takip/data/models/supplier_model.dart';
import 'package:stok_takip/data/models/user_model.dart';
import 'package:stok_takip/features/products/data/product_repository.dart';
import 'package:stok_takip/features/products/providers/product_provider.dart';

void main() {
  late Database db;
  late ProductRepository repository;

  late int electronicsCategoryId;
  late int officeCategoryId;
  late int mainSupplierId;
  late int adminUserId;

  setUp(() async {
    db = await DatabaseHelper.openTestDatabase();
    repository = ProductRepository(database: db);

    electronicsCategoryId = await db.insert(
      DatabaseHelper.tableCategories,
      const CategoryModel(
        name: 'Elektronik',
        description: 'Bilgisayar ve çevre birimleri',
      ).toMap(),
    );

    officeCategoryId = await db.insert(
      DatabaseHelper.tableCategories,
      const CategoryModel(name: 'Ofis', description: 'Kırtasiye').toMap(),
    );

    mainSupplierId = await db.insert(
      DatabaseHelper.tableSuppliers,
      const SupplierModel(
        name: 'Anadolu Tedarik A.Ş.',
        phone: '0212 555 00 00',
        email: 'info@anadolutedarik.test',
      ).toMap(),
    );

    adminUserId = await db.insert(
      DatabaseHelper.tableUsers,
      const UserModel(
        username: 'admin',
        passwordHash: 'hashed_secret',
        role: UserModel.roleAdmin,
      ).toMap(),
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('DatabaseHelper şema ve kısıtlar', () {
    test('PRAGMA foreign_keys etkin ve 5 tablo oluşturulmuştur', () async {
      final fkResult = await db.rawQuery('PRAGMA foreign_keys');
      expect(Sqflite.firstIntValue(fkResult), 1);

      final tables = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table'",
      );
      final tableNames = tables.map((row) => row['name'] as String).toSet();
      expect(
        tableNames,
        containsAll(<String>[
          DatabaseHelper.tableUsers,
          DatabaseHelper.tableCategories,
          DatabaseHelper.tableSuppliers,
          DatabaseHelper.tableProducts,
          DatabaseHelper.tableStockMovements,
        ]),
      );

      final indexes = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'index'",
      );
      final indexNames = indexes.map((row) => row['name'] as String).toSet();
      expect(
        indexNames,
        containsAll(<String>[
          'idx_products_active_category',
          'idx_products_name',
          'idx_stock_movements_product_id',
          'idx_stock_movements_created_at',
        ]),
      );
    });

    test('eşzamanlı database getter çağrıları tek bağlantıyı paylaşır', () async {
      final helper = DatabaseHelper.inMemory();
      try {
        final dbs = await Future.wait<Database>(<Future<Database>>[
          helper.database,
          helper.database,
          helper.database,
        ]);
        expect(identical(dbs[0], dbs[1]), isTrue);
        expect(identical(dbs[1], dbs[2]), isTrue);
      } finally {
        await helper.close();
      }
    });

    test('geçersiz foreign key ve CHECK kısıtları reddedilir', () async {
      // Geçersiz role CHECK kısıtı
      await expectLater(
        () => db.insert(DatabaseHelper.tableUsers, <String, Object?>{
          'username': 'bad_role',
          'password_hash': 'hash',
          'role': 'guest',
        }),
        throwsA(isA<DatabaseException>()),
      );

      // Geçersiz category_id foreign key kısıtı
      await expectLater(
        () => db.insert(DatabaseHelper.tableProducts, <String, Object?>{
          'sku': 'FK-ERR-01',
          'name': 'Hatalı Kategori',
          'category_id': 9999,
          'supplier_id': mainSupplierId,
          'unit_price': 10.0,
          'current_stock': 5,
          'min_stock_level': 1,
          'is_deleted': 0,
          'created_at': DateTime(2026, 1, 1).toIso8601String(),
        }),
        throwsA(isA<DatabaseException>()),
      );
    });
  });

  group('Ortak modeller', () {
    test('ProductModel stockStatus ve toMap kurallarını doğru uygular', () {
      final now = DateTime(2026, 5, 1, 10, 30);

      final outOfStock = ProductModel(
        id: 1,
        sku: 'SKU-001',
        name: 'Tükenen Ürün',
        categoryId: electronicsCategoryId,
        supplierId: mainSupplierId,
        unitPrice: 50.0,
        currentStock: 0,
        minStockLevel: 5,
        createdAt: now,
        categoryName: 'Elektronik',
        supplierName: 'Anadolu Tedarik A.Ş.',
      );
      expect(outOfStock.stockStatus, StockStatus.outOfStock);
      expect(outOfStock.totalInventoryValue, 0.0);

      final criticalAtBoundary = outOfStock.copyWith(currentStock: 5);
      expect(criticalAtBoundary.stockStatus, StockStatus.critical);
      expect(criticalAtBoundary.totalInventoryValue, 250.0);

      final criticalBelowBoundary = outOfStock.copyWith(currentStock: 1);
      expect(criticalBelowBoundary.stockStatus, StockStatus.critical);

      final normal = outOfStock.copyWith(currentStock: 6);
      expect(normal.stockStatus, StockStatus.normal);
      expect(normal.totalInventoryValue, 300.0);

      final map = outOfStock.toMap();
      expect(map.containsKey('category_name'), isFalse);
      expect(map.containsKey('supplier_name'), isFalse);
      expect(map['is_deleted'], 0);
    });

    test('tüm modeller fromMap/toMap/copyWith döngüsünü korur', () {
      final now = DateTime(2026, 5, 1, 12, 0);

      final user = UserModel.fromMap(
        const UserModel(
          id: 1,
          username: 'staff1',
          passwordHash: 'hash',
          role: UserModel.roleStaff,
          isActive: false,
        ).toMap(),
      );
      expect(user.isAdmin, isFalse);
      expect(user.isActive, isFalse);
      expect(user.copyWith(isActive: true).isActive, isTrue);

      final category = CategoryModel.fromMap(
        const CategoryModel(id: 2, name: 'Test', description: 'Açıklama')
            .toMap(),
      );
      expect(category.copyWith(description: null).description, isNull);

      final supplier = SupplierModel.fromMap(
        const SupplierModel(
          id: 3,
          name: 'Tedarikçi',
          phone: '555',
          email: 'a@b.c',
        ).toMap(),
      );
      expect(supplier.copyWith(phone: null).phone, isNull);

      final movement = StockMovementModel.fromMap(
        StockMovementModel(
          id: 4,
          productId: 1,
          userId: 1,
          type: StockMovementModel.typeIn,
          quantity: 10,
          previousStock: 0,
          newStock: 10,
          note: 'İlk giriş',
          createdAt: now,
        ).toMap(),
      );
      expect(movement.newStock, 10);
      expect(movement.copyWith(note: null).note, isNull);
    });
  });

  group('ProductRepository CRUD ve İş Kuralları', () {
    test('ürün ekler, JOIN ile okur ve günceller', () async {
      final createdAt = DateTime(2026, 5, 10, 14, 0);
      final insertedId = await repository.insertProduct(
        ProductModel(
          sku: '  elk-100  ',
          name: '  Kablosuz Klavye  ',
          categoryId: electronicsCategoryId,
          supplierId: mainSupplierId,
          unitPrice: 749.90,
          currentStock: 25,
          minStockLevel: 5,
          createdAt: createdAt,
        ),
      );

      final fetched = await repository.getProductById(insertedId);
      expect(fetched, isNotNull);
      expect(fetched!.sku, 'ELK-100');
      expect(fetched.name, 'Kablosuz Klavye');
      expect(fetched.categoryName, 'Elektronik');
      expect(fetched.supplierName, 'Anadolu Tedarik A.Ş.');
      expect(fetched.stockStatus, StockStatus.normal);

      // Kendi SKU'sunu koruyarak güncelleme başarılı olmalı ve created_at korunmalı
      await repository.updateProduct(
        fetched.copyWith(
          name: 'Mekanik Klavye',
          unitPrice: 1299.50,
          createdAt: DateTime(2099, 1, 1),
        ),
      );

      final updated = await repository.getProductById(insertedId);
      expect(updated!.name, 'Mekanik Klavye');
      expect(updated.unitPrice, 1299.50);
      expect(updated.createdAt, createdAt);

      // preserveStock: true ile mevcut stok ezilmemeli
      await repository.updateProduct(
        updated.copyWith(name: 'Mekanik Klavye Pro', currentStock: 999),
        preserveStock: true,
      );
      final preserved = await repository.getProductById(insertedId);
      expect(preserved!.name, 'Mekanik Klavye Pro');
      expect(preserved.currentStock, 25);
    });

    test('geçersiz kategori/tedarikçi foreign key ihlali okunabilir ValidationException fırlatır', () async {
      await expectLater(
        () => repository.insertProduct(
          ProductModel(
            sku: 'FKV-001',
            name: 'Geçersiz FK Ürün',
            categoryId: 99999,
            supplierId: mainSupplierId,
            unitPrice: 50.0,
            currentStock: 5,
            minStockLevel: 1,
            createdAt: DateTime(2026, 5, 10),
          ),
        ),
        throwsA(
          isA<ValidationException>().having(
            (e) => e.message,
            'message',
            contains('kategori veya tedarikçi'),
          ),
        ),
      );
    });

    test('repository düzeyinde geçersiz veriler ValidationException fırlatır', () async {
      final now = DateTime(2026, 5, 10);
      await expectLater(
        () => repository.insertProduct(
          ProductModel(
            sku: 'VAL-001',
            name: 'A',
            categoryId: electronicsCategoryId,
            supplierId: mainSupplierId,
            unitPrice: 10.0,
            currentStock: 5,
            minStockLevel: 1,
            createdAt: now,
          ),
        ),
        throwsA(isA<ValidationException>()),
      );

      await expectLater(
        () => repository.insertProduct(
          ProductModel(
            sku: 'VAL-002',
            name: 'Geçerli Ad',
            categoryId: electronicsCategoryId,
            supplierId: mainSupplierId,
            unitPrice: 0.0,
            currentStock: 5,
            minStockLevel: 1,
            createdAt: now,
          ),
        ),
        throwsA(isA<ValidationException>()),
      );

      await expectLater(
        () => repository.insertProduct(
          ProductModel(
            sku: 'VAL-003',
            name: 'Geçerli Ad',
            categoryId: electronicsCategoryId,
            supplierId: mainSupplierId,
            unitPrice: 10.123,
            currentStock: 5,
            minStockLevel: 1,
            createdAt: now,
          ),
        ),
        throwsA(isA<ValidationException>()),
      );

      await expectLater(
        () => repository.insertProduct(
          ProductModel(
            sku: 'VAL-004',
            name: 'Geçerli Ad',
            categoryId: electronicsCategoryId,
            supplierId: mainSupplierId,
            unitPrice: 10.0,
            currentStock: -1,
            minStockLevel: 1,
            createdAt: now,
          ),
        ),
        throwsA(isA<ValidationException>()),
      );
    });

    test('Türkçe karakterlerde büyük/küçük harf duyarsız arama çalışır', () async {
      final now = DateTime(2026, 5, 10);
      await repository.insertProduct(
        ProductModel(
          sku: 'TRK-001',
          name: 'Şarj Kablosu',
          categoryId: electronicsCategoryId,
          supplierId: mainSupplierId,
          unitPrice: 199.90,
          currentStock: 10,
          minStockLevel: 2,
          createdAt: now,
        ),
      );
      await repository.insertProduct(
        ProductModel(
          sku: 'TRK-002',
          name: 'İstanbul Kahve Makinesi',
          categoryId: electronicsCategoryId,
          supplierId: mainSupplierId,
          unitPrice: 2500.0,
          currentStock: 5,
          minStockLevel: 2,
          createdAt: now,
        ),
      );
      await repository.insertProduct(
        ProductModel(
          sku: 'TRK-003',
          name: 'Iğdır Özel Çanta',
          categoryId: officeCategoryId,
          supplierId: mainSupplierId,
          unitPrice: 400.0,
          currentStock: 8,
          minStockLevel: 2,
          createdAt: now,
        ),
      );

      expect(
        (await repository.getActiveProducts(searchQuery: 'şarj'))
            .map((p) => p.sku),
        <String>['TRK-001'],
      );
      expect(
        (await repository.getActiveProducts(searchQuery: 'ŞARJ'))
            .map((p) => p.sku),
        <String>['TRK-001'],
      );
      expect(
        (await repository.getActiveProducts(searchQuery: 'istanbul'))
            .map((p) => p.sku),
        <String>['TRK-002'],
      );
      expect(
        (await repository.getActiveProducts(searchQuery: 'İSTANBUL'))
            .map((p) => p.sku),
        <String>['TRK-002'],
      );
      expect(
        (await repository.getActiveProducts(searchQuery: 'IĞDIR'))
            .map((p) => p.sku),
        <String>['TRK-003'],
      );
      expect(
        (await repository.getActiveProducts(searchQuery: 'çanta'))
            .map((p) => p.sku),
        <String>['TRK-003'],
      );
    });

    test('aynı SKU eklendiğinde veya güncellendiğinde DuplicateSkuException fırlatır', () async {
      final now = DateTime(2026, 5, 10);
      final id1 = await repository.insertProduct(
        ProductModel(
          sku: 'ELK-001',
          name: 'Mouse',
          categoryId: electronicsCategoryId,
          supplierId: mainSupplierId,
          unitPrice: 250.0,
          currentStock: 10,
          minStockLevel: 3,
          createdAt: now,
        ),
      );

      // Aynı SKU (küçük harfle bile olsa) eklenemez
      await expectLater(
        () => repository.insertProduct(
          ProductModel(
            sku: 'elk-001',
            name: 'Başka Mouse',
            categoryId: electronicsCategoryId,
            supplierId: mainSupplierId,
            unitPrice: 300.0,
            currentStock: 5,
            minStockLevel: 2,
            createdAt: now,
          ),
        ),
        throwsA(isA<DuplicateSkuException>()),
      );

      final id2 = await repository.insertProduct(
        ProductModel(
          sku: 'ELK-002',
          name: 'Monitör',
          categoryId: electronicsCategoryId,
          supplierId: mainSupplierId,
          unitPrice: 4500.0,
          currentStock: 4,
          minStockLevel: 2,
          createdAt: now,
        ),
      );

      final product2 = (await repository.getProductById(id2))!;
      expect(id1, isNot(equals(id2)));

      // Başka ürünün SKU'suna güncellenemez
      await expectLater(
        () => repository.updateProduct(product2.copyWith(sku: 'ELK-001')),
        throwsA(isA<DuplicateSkuException>()),
      );
    });

    test('hareketi olmayan ürün fiziksel olarak silinir (hardDeleted)', () async {
      final id = await repository.insertProduct(
        ProductModel(
          sku: 'OFS-001',
          name: 'A4 Kağıt',
          categoryId: officeCategoryId,
          supplierId: mainSupplierId,
          unitPrice: 120.0,
          currentStock: 15,
          minStockLevel: 5,
          createdAt: DateTime(2026, 5, 10),
        ),
      );

      final result = await repository.deleteProduct(id);
      expect(result, ProductDeleteResult.hardDeleted);

      final rawRows = await db.query(
        DatabaseHelper.tableProducts,
        where: 'id = ?',
        whereArgs: <Object?>[id],
      );
      expect(rawRows, isEmpty);
    });

    test('hareketi olan ürün mantıksal olarak pasife alınır (softDeleted) ve SKU korunur', () async {
      final now = DateTime(2026, 5, 10);
      final id = await repository.insertProduct(
        ProductModel(
          sku: 'ELK-SOFT-1',
          name: 'USB Hub',
          categoryId: electronicsCategoryId,
          supplierId: mainSupplierId,
          unitPrice: 350.0,
          currentStock: 10,
          minStockLevel: 2,
          createdAt: now,
        ),
      );

      // Ürüne stok hareketi ekle
      await db.insert(
        DatabaseHelper.tableStockMovements,
        StockMovementModel(
          productId: id,
          userId: adminUserId,
          type: StockMovementModel.typeIn,
          quantity: 10,
          previousStock: 0,
          newStock: 10,
          note: 'Başlangıç stoğu',
          createdAt: now,
        ).toMap(),
      );

      final result = await repository.deleteProduct(id);
      expect(result, ProductDeleteResult.softDeleted);

      // Aktif sorgulardan düşmeli
      expect(await repository.getProductById(id), isNull);
      expect(await repository.getActiveProducts(), isEmpty);

      // Veritabanında is_deleted = 1 olarak kalmalı
      final rawRows = await db.query(
        DatabaseHelper.tableProducts,
        where: 'id = ?',
        whereArgs: <Object?>[id],
      );
      expect(rawRows, hasLength(1));
      expect(rawRows.first['is_deleted'], 1);

      // Pasife alınmış ürünün SKU'su yeni kayıtta kullanılamamalı
      expect(await repository.isSkuUnique('ELK-SOFT-1'), isFalse);
      await expectLater(
        () => repository.insertProduct(
          ProductModel(
            sku: 'ELK-SOFT-1',
            name: 'Yeni USB Hub',
            categoryId: electronicsCategoryId,
            supplierId: mainSupplierId,
            unitPrice: 390.0,
            currentStock: 3,
            minStockLevel: 1,
            createdAt: now,
          ),
        ),
        throwsA(isA<DuplicateSkuException>()),
      );
    });

    test('arama (isim/SKU), kategori ve stok durumu filtreleri birlikte çalışır', () async {
      final now = DateTime(2026, 5, 10);
      await repository.insertProduct(
        ProductModel(
          sku: 'ELK-NORM-1',
          name: 'Gaming Laptop',
          categoryId: electronicsCategoryId,
          supplierId: mainSupplierId,
          unitPrice: 35000.0,
          currentStock: 12,
          minStockLevel: 5,
          createdAt: now,
        ),
      );
      await repository.insertProduct(
        ProductModel(
          sku: 'ELK-CRIT-2',
          name: 'Bluetooth Kulaklık',
          categoryId: electronicsCategoryId,
          supplierId: mainSupplierId,
          unitPrice: 1200.0,
          currentStock: 3,
          minStockLevel: 5,
          createdAt: now,
        ),
      );
      await repository.insertProduct(
        ProductModel(
          sku: 'OFS-OUT-3',
          name: 'Tükenmez Kalem Seti',
          categoryId: officeCategoryId,
          supplierId: mainSupplierId,
          unitPrice: 85.0,
          currentStock: 0,
          minStockLevel: 10,
          createdAt: now,
        ),
      );

      // Tüm aktif ürünler
      expect(await repository.getActiveProducts(), hasLength(3));

      // İsim araması (case-insensitive)
      final byName = await repository.getActiveProducts(searchQuery: 'laptop');
      expect(byName.map((p) => p.sku), <String>['ELK-NORM-1']);

      // SKU araması (case-insensitive)
      final bySku = await repository.getActiveProducts(searchQuery: 'crit-2');
      expect(bySku.map((p) => p.sku), <String>['ELK-CRIT-2']);

      // Kategori filtresi
      final byCategory = await repository.getActiveProducts(
        categoryId: officeCategoryId,
      );
      expect(byCategory.map((p) => p.sku), <String>['OFS-OUT-3']);

      // Stok durumu filtreleri
      final normals = await repository.getActiveProducts(
        status: StockStatus.normal,
      );
      expect(normals.map((p) => p.sku), <String>['ELK-NORM-1']);

      final criticals = await repository.getActiveProducts(
        status: StockStatus.critical,
      );
      expect(criticals.map((p) => p.sku), <String>['ELK-CRIT-2']);

      final outOfStocks = await repository.getActiveProducts(
        status: StockStatus.outOfStock,
      );
      expect(outOfStocks.map((p) => p.sku), <String>['OFS-OUT-3']);

      // Birleşik filtre
      final combined = await repository.getActiveProducts(
        searchQuery: 'elk',
        categoryId: electronicsCategoryId,
        status: StockStatus.critical,
      );
      expect(combined.map((p) => p.sku), <String>['ELK-CRIT-2']);
    });

    test('getCategories ve getSuppliers kayıtları sıralı döndürür', () async {
      final categories = await repository.getCategories();
      final suppliers = await repository.getSuppliers();

      expect(categories.map((c) => c.name), <String>['Elektronik', 'Ofis']);
      expect(suppliers.map((s) => s.name), <String>['Anadolu Tedarik A.Ş.']);
    });
  });

  group('ProductProvider durum yönetimi', () {
    test('CRUD ve filtre işlemlerinden sonra listeyi otomatik yeniler', () async {
      final provider = ProductProvider(repository: repository);
      await provider.initialize();

      expect(provider.categories, hasLength(2));
      expect(provider.suppliers, hasLength(1));
      expect(provider.products, isEmpty);

      final id = await provider.addProduct(
        ProductModel(
          sku: 'PRV-001',
          name: 'Masa Lambası',
          categoryId: officeCategoryId,
          supplierId: mainSupplierId,
          unitPrice: 450.0,
          currentStock: 2,
          minStockLevel: 5,
          createdAt: DateTime(2026, 5, 11),
        ),
      );
      expect(provider.products, hasLength(1));
      expect(provider.products.first.id, id);

      await provider.setSearchQuery('olmayan');
      expect(provider.products, isEmpty);

      await provider.clearFilters();
      expect(provider.products, hasLength(1));

      await provider.setStockStatusFilter(StockStatus.critical);
      expect(provider.products, hasLength(1));

      // Mutasyon hatası liste ekranının errorMessage durumunu kirletmemeli
      await expectLater(
        () => provider.addProduct(
          ProductModel(
            sku: 'PRV-001',
            name: 'Çakışan Ürün',
            categoryId: officeCategoryId,
            supplierId: mainSupplierId,
            unitPrice: 100.0,
            currentStock: 1,
            minStockLevel: 1,
            createdAt: DateTime(2026, 5, 11),
          ),
        ),
        throwsA(isA<DuplicateSkuException>()),
      );
      expect(provider.errorMessage, isNull);

      final deleteResult = await provider.deleteProduct(id);
      expect(deleteResult, ProductDeleteResult.hardDeleted);
      expect(provider.products, isEmpty);

      provider.dispose();
    });
  });
}
