const Object _unset = Object();

/// Bir ürünün mevcut stok ve kritik stok eşiğine göre hesaplanan stok durumu.
enum StockStatus {
  outOfStock('Tükendi'),
  critical('Kritik'),
  normal('Normal');

  const StockStatus(this.label);

  /// Kullanıcı arayüzünde gösterilen Türkçe etiket.
  final String label;
}

/// `products` tablosunu temsil eden veri modeli.
class ProductModel {
  const ProductModel({
    this.id,
    required this.sku,
    required this.name,
    required this.categoryId,
    required this.supplierId,
    required this.unitPrice,
    this.currentStock = 0,
    this.minStockLevel = 0,
    this.isDeleted = false,
    required this.createdAt,
    this.categoryName,
    this.supplierName,
  });

  final int? id;
  final String sku;
  final String name;
  final int categoryId;
  final int supplierId;
  final double unitPrice;
  final int currentStock;
  final int minStockLevel;
  final bool isDeleted;
  final DateTime createdAt;

  /// SQL `LEFT JOIN` sorgularından dolan opsiyonel kategori adı (`toMap()` dışı).
  final String? categoryName;

  /// SQL `LEFT JOIN` sorgularından dolan opsiyonel tedarikçi adı (`toMap()` dışı).
  final String? supplierName;

  /// Mevcut stok miktarına göre stok durumunu hesaplar:
  /// - `currentStock == 0` -> [StockStatus.outOfStock] (Tükendi)
  /// - `0 < currentStock <= minStockLevel` -> [StockStatus.critical] (Kritik)
  /// - `currentStock > minStockLevel` -> [StockStatus.normal] (Normal)
  StockStatus get stockStatus {
    if (currentStock <= 0) {
      return StockStatus.outOfStock;
    }
    if (currentStock <= minStockLevel) {
      return StockStatus.critical;
    }
    return StockStatus.normal;
  }

  /// Toplam envanter değeri (`currentStock * unitPrice`).
  double get totalInventoryValue => currentStock * unitPrice;

  factory ProductModel.fromMap(Map<String, dynamic> map) {
    return ProductModel(
      id: map['id'] as int?,
      sku: map['sku'] as String,
      name: map['name'] as String,
      categoryId: map['category_id'] as int,
      supplierId: map['supplier_id'] as int,
      unitPrice: (map['unit_price'] as num).toDouble(),
      currentStock: map['current_stock'] as int? ?? 0,
      minStockLevel: map['min_stock_level'] as int? ?? 0,
      isDeleted: (map['is_deleted'] as int? ?? 0) == 1,
      createdAt: DateTime.parse(map['created_at'] as String),
      categoryName: map['category_name'] as String?,
      supplierName: map['supplier_name'] as String?,
    );
  }

  /// Veritabanına yazılacak sütun haritasını döndürür.
  /// `categoryName` ve `supplierName` yalnızca okuma amaçlı olduğundan dahil edilmez.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      if (id != null) 'id': id,
      'sku': sku,
      'name': name,
      'category_id': categoryId,
      'supplier_id': supplierId,
      'unit_price': unitPrice,
      'current_stock': currentStock,
      'min_stock_level': minStockLevel,
      'is_deleted': isDeleted ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
    };
  }

  ProductModel copyWith({
    int? id,
    String? sku,
    String? name,
    int? categoryId,
    int? supplierId,
    double? unitPrice,
    int? currentStock,
    int? minStockLevel,
    bool? isDeleted,
    DateTime? createdAt,
    Object? categoryName = _unset,
    Object? supplierName = _unset,
  }) {
    return ProductModel(
      id: id ?? this.id,
      sku: sku ?? this.sku,
      name: name ?? this.name,
      categoryId: categoryId ?? this.categoryId,
      supplierId: supplierId ?? this.supplierId,
      unitPrice: unitPrice ?? this.unitPrice,
      currentStock: currentStock ?? this.currentStock,
      minStockLevel: minStockLevel ?? this.minStockLevel,
      isDeleted: isDeleted ?? this.isDeleted,
      createdAt: createdAt ?? this.createdAt,
      categoryName: identical(categoryName, _unset)
          ? this.categoryName
          : categoryName as String?,
      supplierName: identical(supplierName, _unset)
          ? this.supplierName
          : supplierName as String?,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ProductModel &&
        other.id == id &&
        other.sku == sku &&
        other.name == name &&
        other.categoryId == categoryId &&
        other.supplierId == supplierId &&
        other.unitPrice == unitPrice &&
        other.currentStock == currentStock &&
        other.minStockLevel == minStockLevel &&
        other.isDeleted == isDeleted &&
        other.createdAt == createdAt &&
        other.categoryName == categoryName &&
        other.supplierName == supplierName;
  }

  @override
  int get hashCode => Object.hash(
    id,
    sku,
    name,
    categoryId,
    supplierId,
    unitPrice,
    currentStock,
    minStockLevel,
    isDeleted,
    createdAt,
    categoryName,
    supplierName,
  );

  @override
  String toString() =>
      'ProductModel(id: $id, sku: $sku, name: $name, stock: $currentStock/$minStockLevel, price: $unitPrice)';
}
