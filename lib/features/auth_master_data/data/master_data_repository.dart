import 'package:sqflite/sqflite.dart';

import '../../../core/errors/app_exception.dart';
import '../../../data/db/database_helper.dart';
import '../../../data/db/user_access.dart';

enum MasterDataKind {
  category('Kategoriler', DatabaseHelper.tableCategories, 'category_id'),
  supplier('Tedarikçiler', DatabaseHelper.tableSuppliers, 'supplier_id');

  const MasterDataKind(this.title, this.table, this.productColumn);

  final String title;
  final String table;
  final String productColumn;
}

class MasterDataEntry {
  const MasterDataEntry({
    this.id,
    required this.name,
    this.description,
    this.phone,
    this.email,
  });

  final int? id;
  final String name;
  final String? description;
  final String? phone;
  final String? email;
}

class MasterDataRepository {
  MasterDataRepository(this._database);

  final DatabaseHelper _database;

  Future<List<MasterDataEntry>> getEntries(MasterDataKind kind) async {
    final db = await _database.database;
    final rows = await db.query(
      kind.table,
      where: 'is_deleted = 0',
      orderBy: 'name COLLATE NOCASE',
    );
    return rows
        .map(
          (row) => MasterDataEntry(
            id: row['id'] as int,
            name: row['name'] as String,
            description: row['description'] as String?,
            phone: row['phone'] as String?,
            email: row['email'] as String?,
          ),
        )
        .toList();
  }

  Future<void> save(
    int userId,
    MasterDataKind kind,
    MasterDataEntry entry,
  ) async {
    final name = entry.name.trim();
    if (name.isEmpty) throw const ValidationException('Ad boş bırakılamaz.');

    final db = await _database.database;
    try {
      await db.transaction((txn) async {
        await requireUserAccess(txn, userId, adminOnly: true);
        final values = <String, Object?>{
          'name': name,
          if (kind == MasterDataKind.category)
            'description': _optionalText(entry.description),
          if (kind == MasterDataKind.supplier) ...{
            'phone': _optionalText(entry.phone),
            'email': _optionalText(entry.email),
          },
        };
        if (entry.id != null) {
          final updated = await txn.update(
            kind.table,
            values,
            where: 'id = ? AND is_deleted = 0',
            whereArgs: [entry.id],
          );
          if (updated == 0) {
            throw const ValidationException('Kayıt bulunamadı.');
          }
          return;
        }
        if (kind == MasterDataKind.category) {
          final restored = await txn.update(
            kind.table,
            {...values, 'is_deleted': 0},
            where: 'name = ? AND is_deleted = 1',
            whereArgs: [name],
          );
          if (restored > 0) return;
        }
        await txn.insert(kind.table, values);
      });
    } on DatabaseException catch (error) {
      if (error.isUniqueConstraintError()) {
        throw const ValidationException('Bu adla bir kategori zaten var.');
      }
      rethrow;
    }
  }

  Future<void> delete(int userId, MasterDataKind kind, int entryId) async {
    final db = await _database.database;
    await db.transaction((txn) async {
      await requireUserAccess(txn, userId, adminOnly: true);
      final products = await txn.query(
        DatabaseHelper.tableProducts,
        columns: ['is_deleted'],
        where: '${kind.productColumn} = ?',
        whereArgs: [entryId],
        orderBy: 'is_deleted',
        limit: 1,
      );
      if (products.isEmpty) {
        await txn.delete(kind.table, where: 'id = ?', whereArgs: [entryId]);
      } else if (products.first['is_deleted'] == 0) {
        throw const ValidationException('Bu kayda bağlı aktif ürünler var.');
      } else {
        // Keep the referenced row so past movements retain their labels.
        await txn.update(
          kind.table,
          {'is_deleted': 1},
          where: 'id = ?',
          whereArgs: [entryId],
        );
      }
    });
  }

  static String? _optionalText(String? value) =>
      value == null || value.trim().isEmpty ? null : value.trim();
}
