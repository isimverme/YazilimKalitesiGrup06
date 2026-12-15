import 'dart:io';

import 'package:csv/csv.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../data/models/product_model.dart';
import '../../products/data/product_repository.dart';
import '../../stock_movements/data/stock_repository.dart';

class InventoryReport {
  const InventoryReport(this.products, this.movements);

  final List<ProductModel> products;
  final List<MovementEntry> movements;
}

class ReportRepository {
  ReportRepository(this._products, this._stock);

  final ProductRepository _products;
  final StockRepository _stock;

  Future<InventoryReport> load({
    int? categoryId,
    String? type,
    DateTime? start,
    DateTime? end,
  }) async {
    final (products, movements) = await (
      _products.getActiveProducts(categoryId: categoryId),
      _stock.getMovements(
        categoryId: categoryId,
        type: type,
        start: start,
        endExclusive: end == null
            ? null
            : DateTime(end.year, end.month, end.day + 1),
      ),
    ).wait;
    if (type == null && start == null && end == null) {
      return InventoryReport(products, movements);
    }
    final matchingIds = movements
        .map((entry) => entry.movement.productId)
        .toSet();
    return InventoryReport(
      products.where((product) => matchingIds.contains(product.id)).toList(),
      movements,
    );
  }

  Future<String?> export(
    InventoryReport report, {
    required bool movements,
  }) async {
    final name = movements ? 'stok_hareketleri' : 'guncel_stok';
    final fileName = '${name}_${DateTime.now().microsecondsSinceEpoch}.csv';
    final document = encodeCsv(report, movements: movements);
    if (Platform.isAndroid) {
      final saved = await const MethodChannel(
        'stok_takip/csv',
      ).invokeMethod<bool>('save', {'name': fileName, 'content': document});
      return saved == true ? fileName : null;
    }

    final documents = await getApplicationDocumentsDirectory();
    final directory = await Directory(
      p.join(documents.path, 'stok_takip_raporlari'),
    ).create(recursive: true);
    final file = await File(
      p.join(directory.path, fileName),
    ).writeAsString(document, flush: true);
    return file.path;
  }

  static String encodeCsv(InventoryReport report, {required bool movements}) {
    final content = const ListToCsvConverter(fieldDelimiter: ';').convert(
      movements
          ? _movementRows(report.movements)
          : _productRows(report.products),
    );
    return '\uFEFF$content';
  }

  static List<List<Object?>> _movementRows(List<MovementEntry> entries) => [
    [
      'Tarih',
      'SKU',
      'Ürün',
      'Kategori',
      'İşlem',
      'Miktar',
      'Önceki stok',
      'Yeni stok',
      'Kullanıcı',
      'Açıklama',
    ],
    for (final entry in entries)
      [
        entry.movement.createdAt.toLocal().toIso8601String(),
        _spreadsheetText(entry.sku),
        _spreadsheetText(entry.productName),
        _spreadsheetText(entry.categoryName),
        entry.movement.type,
        entry.movement.quantity,
        entry.movement.previousStock,
        entry.movement.newStock,
        _spreadsheetText(entry.username),
        _spreadsheetText(entry.movement.note ?? ''),
      ],
  ];

  static List<List<Object?>> _productRows(List<ProductModel> products) => [
    [
      'SKU',
      'Ürün',
      'Kategori',
      'Tedarikçi',
      'Mevcut stok',
      'Kritik eşik',
      'Durum',
      'Birim fiyat (TRY)',
      'Envanter değeri (TRY)',
    ],
    for (final product in products)
      [
        _spreadsheetText(product.sku),
        _spreadsheetText(product.name),
        _spreadsheetText(product.categoryName ?? ''),
        _spreadsheetText(product.supplierName ?? ''),
        product.currentStock,
        product.minStockLevel,
        product.stockStatus.label,
        product.unitPrice.toStringAsFixed(2).replaceAll('.', ','),
        product.totalInventoryValue.toStringAsFixed(2).replaceAll('.', ','),
      ],
  ];

  static final _formulaPrefix = RegExp(r'^\s*[=+@-]|^[\t\r\n]');

  static String _spreadsheetText(String value) =>
      _formulaPrefix.hasMatch(value) ? "'$value" : value;
}
