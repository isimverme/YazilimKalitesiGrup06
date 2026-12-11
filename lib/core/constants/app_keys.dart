import 'package:flutter/foundation.dart';

/// Otomatik widget ve entegrasyon testleri için sabit [ValueKey] tanımları.
abstract final class AppKeys {
  // Ürün listesi ve filtreleme
  static const ValueKey<String> productSearchField = ValueKey<String>(
    'productSearchField',
  );
  static const ValueKey<String> productCategoryFilter = ValueKey<String>(
    'productCategoryFilter',
  );
  static const ValueKey<String> productStatusFilterAll = ValueKey<String>(
    'productStatusFilterAll',
  );
  static const ValueKey<String> productStatusFilterNormal = ValueKey<String>(
    'productStatusFilterNormal',
  );
  static const ValueKey<String> productStatusFilterCritical = ValueKey<String>(
    'productStatusFilterCritical',
  );
  static const ValueKey<String> productStatusFilterOut = ValueKey<String>(
    'productStatusFilterOut',
  );
  static const ValueKey<String> addProductFab = ValueKey<String>(
    'addProductFab',
  );

  // Ürün ekleme / düzenleme formu
  static const ValueKey<String> productNameField = ValueKey<String>(
    'productNameField',
  );
  static const ValueKey<String> productSkuField = ValueKey<String>(
    'productSkuField',
  );
  static const ValueKey<String> productCategoryDropdown = ValueKey<String>(
    'productCategoryDropdown',
  );
  static const ValueKey<String> productSupplierDropdown = ValueKey<String>(
    'productSupplierDropdown',
  );
  static const ValueKey<String> productPriceField = ValueKey<String>(
    'productPriceField',
  );
  static const ValueKey<String> productStockField = ValueKey<String>(
    'productStockField',
  );
  static const ValueKey<String> productMinStockField = ValueKey<String>(
    'productMinStockField',
  );
  static const ValueKey<String> saveProductButton = ValueKey<String>(
    'saveProductButton',
  );

  // Ürün detay ve silme işlemleri
  static const ValueKey<String> editProductButton = ValueKey<String>(
    'editProductButton',
  );
  static const ValueKey<String> deleteProductButton = ValueKey<String>(
    'deleteProductButton',
  );
  static const ValueKey<String> confirmDeleteButton = ValueKey<String>(
    'confirmDeleteButton',
  );
  static const ValueKey<String> cancelDeleteButton = ValueKey<String>(
    'cancelDeleteButton',
  );

  /// Ürün kartları için dinamik key üreteci.
  static ValueKey<String> productCard(int productId) =>
      ValueKey<String>('productCard_$productId');
}
