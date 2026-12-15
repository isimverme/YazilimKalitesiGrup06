import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart' show databaseFactorySqflitePlugin;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Uygulama genelinde kullanılan Singleton SQLite veritabanı yöneticisi.
///
/// Hem mobil (Android/iOS - `sqflite`) hem de masaüstü (Windows/Linux/macOS -
/// `sqflite_common_ffi`) ortamlarını ve birim testleri için izole in-memory
/// veritabanlarını destekler.
class DatabaseHelper {
  DatabaseHelper._internal([this._customPath, this._isInMemory = false]);

  /// Özel veritabanı yolu enjeksiyonu için yardımcı kurucu (örn. testler).
  factory DatabaseHelper.withPath(String path) =>
      DatabaseHelper._internal(path);

  /// Her test için izole bir in-memory veritabanı yöneten örnek üretir.
  factory DatabaseHelper.inMemory() => DatabaseHelper._internal(null, true);

  /// Singleton örnek.
  static final DatabaseHelper instance = DatabaseHelper._internal();

  static const String databaseName = 'stok_takip.db';
  static const int databaseVersion = 2;

  // Tablo adları
  static const String tableUsers = 'users';
  static const String tableCategories = 'categories';
  static const String tableSuppliers = 'suppliers';
  static const String tableProducts = 'products';
  static const String tableStockMovements = 'stock_movements';

  static bool _isFfiInitialized = false;

  final String? _customPath;
  final bool _isInMemory;
  Database? _database;
  Future<Database>? _openingDatabase;

  /// Masaüstü (Windows/Linux/macOS) ve birim test ortamları için FFI
  /// veritabanı fabrikasını başlatır.
  static void initDatabaseFactory({bool force = false}) {
    if (_isFfiInitialized) {
      return;
    }
    if (force ||
        (!kIsWeb &&
            (Platform.isWindows || Platform.isLinux || Platform.isMacOS))) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      _isFfiInitialized = true;
    }
  }

  /// Birim testleri için tek başına izole bir in-memory SQLite veritabanı açar.
  static Future<Database> openTestDatabase() async {
    initDatabaseFactory(force: true);
    return databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: databaseVersion,
        singleInstance: false,
        onConfigure: _onConfigure,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
  }

  /// Açık veritabanı bağlantısını döndürür; henüz açılmadıysa başlatır.
  ///
  /// Eşzamanlı çağrılarda devam eden açılış [Future]'ını paylaşarak yarış
  /// durumunu (race condition) önler.
  Future<Database> get database async {
    final existing = _database;
    if (existing != null && existing.isOpen) {
      return existing;
    }
    final inFlight = _openingDatabase;
    if (inFlight != null) {
      return inFlight;
    }

    final future = _initDatabase();
    _openingDatabase = future;
    try {
      final db = await future;
      _database = db;
      return db;
    } finally {
      if (identical(_openingDatabase, future)) {
        _openingDatabase = null;
      }
    }
  }

  Future<Database> _initDatabase() async {
    if (_isInMemory) {
      return openTestDatabase();
    }

    initDatabaseFactory();
    final factory = _isFfiInitialized
        ? databaseFactoryFfi
        : databaseFactorySqflitePlugin;

    final String dbPath;
    if (_customPath != null) {
      dbPath = _customPath;
    } else {
      final databasesPath = await factory.getDatabasesPath();
      final legacyPath = p.join(databasesPath, databaseName);
      if (_isFfiInitialized && !await File(legacyPath).exists()) {
        final support = await getApplicationSupportDirectory();
        dbPath = p.join(support.path, databaseName);
      } else {
        dbPath = legacyPath;
      }
    }

    return factory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: databaseVersion,
        onConfigure: _onConfigure,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
  }

  /// Her bağlantıda foreign key kısıtlarını etkinleştirir.
  static Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  /// Veritabanı ilk kez oluşturulduğunda 5 temel tabloyu oluşturur.
  static Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableUsers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT NOT NULL UNIQUE,
        password_hash TEXT NOT NULL,
        role TEXT NOT NULL CHECK(role IN ('admin', 'staff')),
        is_active INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableCategories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        description TEXT,
        is_deleted INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableSuppliers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        phone TEXT,
        email TEXT,
        is_deleted INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableProducts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sku TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        category_id INTEGER NOT NULL,
        supplier_id INTEGER NOT NULL,
        unit_price REAL NOT NULL,
        current_stock INTEGER NOT NULL DEFAULT 0,
        min_stock_level INTEGER NOT NULL DEFAULT 0,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        FOREIGN KEY (category_id) REFERENCES $tableCategories(id) ON DELETE RESTRICT,
        FOREIGN KEY (supplier_id) REFERENCES $tableSuppliers(id) ON DELETE RESTRICT
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableStockMovements (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        product_id INTEGER NOT NULL,
        user_id INTEGER NOT NULL,
        type TEXT NOT NULL CHECK(type IN ('IN', 'OUT', 'ADJUST')),
        quantity INTEGER NOT NULL,
        previous_stock INTEGER NOT NULL,
        new_stock INTEGER NOT NULL,
        note TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (product_id) REFERENCES $tableProducts(id) ON DELETE RESTRICT,
        FOREIGN KEY (user_id) REFERENCES $tableUsers(id) ON DELETE RESTRICT
      )
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_products_active_category
      ON $tableProducts (is_deleted, category_id)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_products_name
      ON $tableProducts (name)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_stock_movements_product_id
      ON $tableStockMovements (product_id)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_stock_movements_created_at
      ON $tableStockMovements (created_at)
    ''');
  }

  static Future<void> _onUpgrade(Database db, int oldVersion, int _) async {
    if (oldVersion < 2) {
      for (final table in [tableCategories, tableSuppliers]) {
        await db.execute(
          'ALTER TABLE $table ADD COLUMN is_deleted INTEGER NOT NULL DEFAULT 0',
        );
      }
    }
  }

  /// Açık veritabanı bağlantısını kapatır.
  Future<void> close() async {
    final inFlight = _openingDatabase;
    if (inFlight != null) {
      try {
        await inFlight;
      } catch (_) {}
    }
    final db = _database;
    if (db != null && db.isOpen) {
      await db.close();
    }
    _database = null;
  }
}
