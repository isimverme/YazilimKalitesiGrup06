import 'dart:io';

import 'package:csv/csv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:stok_takip/core/errors/app_exception.dart';
import 'package:stok_takip/data/db/database_helper.dart';
import 'package:stok_takip/data/models/product_model.dart';
import 'package:stok_takip/data/models/stock_movement_model.dart';
import 'package:stok_takip/features/auth_master_data/data/auth_repository.dart';
import 'package:stok_takip/features/auth_master_data/data/master_data_repository.dart';
import 'package:stok_takip/features/dashboard_reports/data/dashboard_repository.dart';
import 'package:stok_takip/features/dashboard_reports/data/demo_repository.dart';
import 'package:stok_takip/features/dashboard_reports/data/report_repository.dart';
import 'package:stok_takip/features/products/data/product_repository.dart';
import 'package:stok_takip/features/products/providers/product_provider.dart';
import 'package:stok_takip/features/stock_movements/data/stock_repository.dart';

void main() {
  late DatabaseHelper helper;
  late Database db;
  late ProductRepository products;
  late StockRepository stock;
  late MasterDataRepository master;
  late DemoRepository demo;
  late int admin;
  late int staff;
  late int category;
  late int supplier;

  setUp(() async {
    helper = DatabaseHelper.inMemory();
    db = await helper.database;
    products = ProductRepository(databaseHelper: helper);
    stock = StockRepository(helper);
    master = MasterDataRepository(helper);
    demo = DemoRepository(helper);
    admin = await db.insert('users', {
      'username': 'test-admin',
      'password_hash': 'test',
      'role': 'admin',
    });
    staff = await db.insert('users', {
      'username': 'test-staff',
      'password_hash': 'test',
      'role': 'staff',
    });
    category = await db.insert('categories', {'name': 'Elektronik'});
    supplier = await db.insert('suppliers', {'name': 'Örnek Tedarikçi'});
  });

  tearDown(() => helper.close());

  Future<int> addProduct({int quantity = 4, String name = 'USB Kablo'}) =>
      products.insertProduct(
        ProductModel(
          sku: 'USB-001',
          name: name,
          categoryId: category,
          supplierId: supplier,
          unitPrice: 10.25,
          minStockLevel: 4,
          currentStock: quantity,
          createdAt: DateTime.now(),
        ),
      );

  Future<StockMovementModel> move(
    int product,
    String type,
    int amount, {
    int? actor,
    String? note,
  }) => stock.recordMovement(
    userId: actor ?? admin,
    productId: product,
    type: type,
    amount: amount,
    note: note,
  );

  test('varsayılan hesaplar, hatalı şifre ve pasif kullanıcı', () async {
    final auth = AuthRepository(helper);
    expect((await auth.signIn(' ADMIN ', 'Admin123!')).isAdmin, isTrue);
    final user = await auth.signIn('staff', 'Staff123!');
    expect(user.isAdmin, isFalse);
    await expectLater(
      auth.signIn('staff', 'yanlış'),
      throwsA(isA<ValidationException>()),
    );
    await db.update(
      'users',
      {'is_active': 0},
      where: 'id = ?',
      whereArgs: [user.id],
    );
    await expectLater(
      auth.signIn('staff', 'Staff123!'),
      throwsA(isA<ValidationException>()),
    );
  });

  test(
    'giriş ve çıkış stok adediyle birlikte kaydedilir ve kritik liste güncellenir',
    () async {
      final id = await addProduct();
      expect((await products.getCriticalProducts()).single.id, id);
      final addition = await move(id, 'IN', 1, actor: staff);
      expect(
        (addition.previousStock, addition.newStock, addition.quantity),
        (4, 5, 1),
      );
      expect(await products.getCriticalProducts(), isEmpty);

      final removal = await move(id, 'OUT', 5, actor: staff);
      expect(
        (removal.previousStock, removal.newStock, removal.quantity),
        (5, 0, 5),
      );
      expect(
        (await products.getCriticalProducts()).single.stockStatus,
        StockStatus.outOfStock,
      );
      final recent = await stock.getMovements(productId: id);
      expect(recent.map((entry) => entry.movement.id), [
        removal.id,
        addition.id,
      ]);
    },
  );

  test('geçersiz miktarlar ve stok sınırları kaydı değiştirmez', () async {
    final id = await addProduct(quantity: 99999);
    await move(id, 'IN', 1);
    for (final (type, amount) in [
      ('IN', 1),
      ('IN', 0),
      ('OUT', -1),
      ('OUT', 100001),
    ]) {
      await expectLater(
        move(id, type, amount),
        throwsA(isA<ValidationException>()),
      );
    }
    expect((await products.getProductById(id))!.currentStock, 100000);
    expect((await stock.getMovements()).length, 1);
  });

  test(
    'sayım yeni stok miktarını yazar, yönetici ve açıklama gerekir',
    () async {
      final id = await addProduct();
      await expectLater(
        move(id, 'ADJUST', 0, actor: staff, note: 'Sayım'),
        throwsA(isA<PermissionException>()),
      );
      await expectLater(
        move(id, 'ADJUST', 0, note: '  '),
        throwsA(isA<ValidationException>()),
      );
      final adjustment = await move(id, 'ADJUST', 0, note: ' Sayım ');
      expect(
        (adjustment.quantity, adjustment.newStock, adjustment.note),
        (4, 0, 'Sayım'),
      );
    },
  );

  test('hareket eklenemezse stok güncellemesi geri alınır', () async {
    final id = await addProduct();
    await db.execute('''
      CREATE TRIGGER reject_movement BEFORE INSERT ON stock_movements
      BEGIN SELECT RAISE(ABORT, 'test rollback'); END
    ''');
    await expectLater(move(id, 'IN', 10), throwsA(isA<DatabaseException>()));
    expect((await products.getProductById(id))!.currentStock, 4);
    expect(await stock.getMovements(), isEmpty);
  });

  test('eşzamanlı çıkışlar mevcut stoku aşamaz', () async {
    final id = await addProduct();
    Future<bool> sell() async {
      try {
        await move(id, 'OUT', 3);
        return true;
      } on ValidationException {
        return false;
      }
    }

    expect(await Future.wait([sell(), sell()]), unorderedEquals([true, false]));
    expect((await products.getProductById(id))!.currentStock, 1);
    expect((await stock.getMovements()).length, 1);
  });

  test(
    'kategori silme aktif üründe engellenir ve arşiv geçmişini korur',
    () async {
      final id = await addProduct();
      await expectLater(
        master.delete(admin, MasterDataKind.category, category),
        throwsA(isA<ValidationException>()),
      );
      await move(id, 'IN', 1);
      await products.deleteProduct(id);
      await master.delete(admin, MasterDataKind.category, category);
      expect(await products.getCategories(), isEmpty);
      expect((await products.getReportCategories()).single.id, category);
      expect((await stock.getMovements()).single.categoryName, 'Elektronik');
    },
  );

  test('personel ürün, ana veri ve demo araçlarını değiştiremez', () async {
    final id = await addProduct();
    final provider = ProductProvider(
      repository: products,
      canManageProducts: false,
    );
    addTearDown(provider.dispose);
    final product = (await products.getProductById(id))!;
    final denied = throwsA(isA<PermissionException>());
    await expectLater(provider.addProduct(product), denied);
    await expectLater(provider.updateProduct(product), denied);
    await expectLater(provider.deleteProduct(id), denied);
    await expectLater(
      master.save(
        staff,
        MasterDataKind.supplier,
        const MasterDataEntry(name: 'Firma'),
      ),
      denied,
    );
    await expectLater(demo.loadDemo(staff), denied);
    await expectLater(demo.resetInventory(staff), denied);
    expect(await products.getProductById(id), isNotNull);
  });

  test(
    'demo 15 ürün ekler, tekrar yükleme çoğaltmaz ve sıfırlama hesapları korur',
    () async {
      expect(await demo.loadDemo(admin), 15);
      expect(await demo.loadDemo(admin), 0);
      final summary = await DashboardRepository(products, stock).load();
      expect(summary.productCount, 15);
      expect(summary.recent.length, 5);
      expect(summary.categories.length, 3);
      expect(summary.criticalCount, 6);
      expect(summary.days.length, 7);
      expect((await stock.getMovements()).length, 30);
      await demo.resetInventory(admin);
      expect(await products.getActiveProducts(), isEmpty);
      expect(await stock.getMovements(), isEmpty);
      expect(await db.query('users'), hasLength(2));
    },
  );

  test(
    'rapor bitiş gününü dahil eder ve CSV filtrelenen kayıtları içerir',
    () async {
      final id = await addProduct(name: '=USB Kablo');
      await move(id, 'IN', 2, note: 'Türkçe; açıklama');
      await move(id, 'OUT', 1);
      final now = DateTime.now();
      final day = DateTime(now.year, now.month, now.day);
      final repository = ReportRepository(products, stock);
      final report = await repository.load(
        categoryId: category,
        type: 'IN',
        start: day,
        end: day,
      );
      expect(report.products.single.currentStock, 5);
      expect(report.movements.single.movement.type, 'IN');
      final csv = ReportRepository.encodeCsv(report, movements: true);
      expect(csv.startsWith('\uFEFF'), isTrue);
      final rows = const CsvToListConverter(
        fieldDelimiter: ';',
      ).convert(csv.substring(1));
      expect(rows, hasLength(2));
      expect(rows.last[2], "'=USB Kablo");
      expect(rows.last.last, 'Türkçe; açıklama');
    },
  );

  test('sürüm 1 veritabanı taşınırken eski kayıtlar korunur', () async {
    final directory = await Directory.systemTemp.createTemp(
      'stok_db_migration_',
    );
    addTearDown(() => directory.delete(recursive: true));
    final path = '${directory.path}${Platform.pathSeparator}legacy.db';
    final legacy = await openDatabase(
      path,
      version: 1,
      onCreate: (db, _) async {
        await db.execute(
          'CREATE TABLE categories (id INTEGER PRIMARY KEY, name TEXT, description TEXT)',
        );
        await db.execute(
          'CREATE TABLE suppliers (id INTEGER PRIMARY KEY, name TEXT, phone TEXT, email TEXT)',
        );
        await db.insert('categories', {'name': 'Eski kategori'});
      },
    );
    await legacy.close();
    final migrated = DatabaseHelper.withPath(path);
    addTearDown(migrated.close);
    final migratedDb = await migrated.database;
    expect(await migratedDb.getVersion(), 2);
    final rows = await migratedDb.query('categories');
    expect(
      (rows.single['name'], rows.single['is_deleted']),
      ('Eski kategori', 0),
    );
  });
}
