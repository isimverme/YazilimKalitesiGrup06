/// Uygulama genelinde kullanılan saf sınır değer ve alan validatörleri.
///
/// Tüm metodlar geçerli değer için `null`, geçersiz değer için kullanıcıya
/// gösterilebilir açık bir Türkçe hata mesajı döndürür.
abstract final class AppValidators {
  static const int productNameMinLength = 2;
  static const int productNameMaxLength = 100;

  static const int skuMinLength = 3;
  static const int skuMaxLength = 20;

  static const double unitPriceMin = 0.01;
  static const double unitPriceMax = 999999.99;

  static const int stockMin = 0;
  static const int stockMax = 100000;

  static const int movementQuantityMin = 1;

  static final RegExp _skuPattern = RegExp(r'^[A-Za-z0-9-]+$');
  static final RegExp _pricePattern = RegExp(r'^\d+(\.\d{1,2})?$');
  static final RegExp _priceTooManyDecimalsPattern = RegExp(r'^\d+\.\d{3,}$');
  static final RegExp _negativeDecimalPattern = RegExp(r'^-\d+(\.\d+)?$');
  static final RegExp _nonNegativeIntegerPattern = RegExp(r'^\d+$');
  static final RegExp _negativeIntegerPattern = RegExp(r'^-\d+$');

  /// SKU kodunu trimleyip büyük harfe normalize eder.
  static String normalizeSku(String value) => value.trim().toUpperCase();

  /// Ürün adı doğrulaması:
  /// - `trim()` sonrası en az 2, en fazla 100 karakter
  /// - Yalnızca boşluk karakterlerinden oluşamaz
  static String? validateProductName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Ürün adı boş bırakılamaz.';
    }
    final trimmed = value.trim();
    if (trimmed.length < productNameMinLength) {
      return 'Ürün adı en az $productNameMinLength karakter olmalıdır.';
    }
    if (trimmed.length > productNameMaxLength) {
      return 'Ürün adı en fazla $productNameMaxLength karakter olmalıdır.';
    }
    return null;
  }

  /// SKU kodu doğrulaması:
  /// - `trim()` sonrası en az 3, en fazla 20 karakter
  /// - Yalnızca İngilizce alfanümerik karakterler ve tire (`^[A-Za-z0-9-]+$`)
  static String? validateSku(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'SKU kodu boş bırakılamaz.';
    }
    final trimmed = value.trim();
    if (trimmed.length < skuMinLength) {
      return 'SKU kodu en az $skuMinLength karakter olmalıdır.';
    }
    if (trimmed.length > skuMaxLength) {
      return 'SKU kodu en fazla $skuMaxLength karakter olmalıdır.';
    }
    if (!_skuPattern.hasMatch(trimmed)) {
      return 'SKU kodu yalnızca harf (A-Z), rakam (0-9) ve tire (-) içerebilir.';
    }
    return null;
  }

  /// Birim fiyat (`unit_price`) doğrulaması:
  /// - En az 0.01, en fazla 999999.99
  /// - En fazla 2 ondalık basamak (`^\d+(\.\d{1,2})?$`)
  /// - Virgül girilirse veya geçersiz metinse açık Türkçe hata mesajı döndürür
  static String? validateUnitPrice(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Birim fiyat boş bırakılamaz.';
    }
    final trimmed = value.trim();
    if (trimmed.contains(',')) {
      return 'Birim fiyat için virgül (,) yerine nokta (.) kullanınız.';
    }
    if (_negativeDecimalPattern.hasMatch(trimmed)) {
      return 'Birim fiyat en az 0.01 olmalıdır.';
    }
    if (_priceTooManyDecimalsPattern.hasMatch(trimmed)) {
      return 'Birim fiyat en fazla 2 ondalık basamak içerebilir.';
    }
    if (!_pricePattern.hasMatch(trimmed)) {
      return 'Geçerli bir birim fiyat giriniz (örn. 125.50).';
    }
    final parsed = double.tryParse(trimmed);
    if (parsed == null) {
      return 'Geçerli bir birim fiyat giriniz (örn. 125.50).';
    }
    if (parsed < unitPriceMin) {
      return 'Birim fiyat en az 0.01 olmalıdır.';
    }
    if (parsed > unitPriceMax) {
      return 'Birim fiyat en fazla 999999.99 olmalıdır.';
    }
    return null;
  }

  /// Stok adedi (`current_stock`) doğrulaması:
  /// - En az 0, en fazla 100000 tam sayı (ondalık kabul etmez)
  static String? validateStock(String? value) {
    return _validateBoundedInteger(
      value,
      fieldName: 'Stok adedi',
      min: stockMin,
      max: stockMax,
    );
  }

  /// Kritik stok eşiği (`min_stock_level`) doğrulaması:
  /// - En az 0, en fazla 100000 tam sayı (ondalık kabul etmez)
  static String? validateMinStockLevel(String? value) {
    return _validateBoundedInteger(
      value,
      fieldName: 'Kritik stok eşiği',
      min: stockMin,
      max: stockMax,
    );
  }

  /// Stok giriş/çıkış miktarı doğrulaması (Kişi 2 için ortak yardımcı):
  /// - En az 1 tam sayı (ondalık kabul etmez)
  static String? validateStockMovementQuantity(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Miktar boş bırakılamaz.';
    }
    final trimmed = value.trim();
    if (trimmed.contains('.') || trimmed.contains(',')) {
      return 'Miktar tam sayı olmalıdır (ondalık kabul edilmez).';
    }
    if (_negativeIntegerPattern.hasMatch(trimmed)) {
      return 'Miktar en az $movementQuantityMin olmalıdır.';
    }
    if (!_nonNegativeIntegerPattern.hasMatch(trimmed)) {
      return 'Miktar geçerli bir tam sayı olmalıdır.';
    }
    final parsed = int.tryParse(trimmed);
    if (parsed == null) {
      return 'Miktar geçerli bir tam sayı olmalıdır.';
    }
    if (parsed < movementQuantityMin) {
      return 'Miktar en az $movementQuantityMin olmalıdır.';
    }
    return null;
  }

  static String? _validateBoundedInteger(
    String? value, {
    required String fieldName,
    required int min,
    required int max,
  }) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName boş bırakılamaz.';
    }
    final trimmed = value.trim();
    if (trimmed.contains('.') || trimmed.contains(',')) {
      return '$fieldName tam sayı olmalıdır (ondalık kabul edilmez).';
    }
    if (_negativeIntegerPattern.hasMatch(trimmed)) {
      return '$fieldName en az $min olmalıdır.';
    }
    if (!_nonNegativeIntegerPattern.hasMatch(trimmed)) {
      return '$fieldName geçerli bir tam sayı olmalıdır.';
    }
    final parsed = int.tryParse(trimmed);
    if (parsed == null || parsed > max) {
      return '$fieldName en fazla $max olmalıdır.';
    }
    if (parsed < min) {
      return '$fieldName en az $min olmalıdır.';
    }
    return null;
  }
}
