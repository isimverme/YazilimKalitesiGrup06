/// Uygulama genelinde kullanılan temel özel hata sınıfı.
class AppException implements Exception {
  const AppException(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => message;
}

/// Sistemde zaten kayıtlı olan bir SKU kodu kullanılmak istendiğinde fırlatılır.
class DuplicateSkuException extends AppException {
  DuplicateSkuException(this.sku, {String? message})
    : super(
        message ??
            'Bu SKU kodu ("$sku") sistemde zaten kayıtlı. Lütfen farklı bir SKU kodu giriniz.',
        code: 'DUPLICATE_SKU',
      );

  final String sku;
}

/// İstenen ürün kaydı veritabanında bulunamadığında fırlatılır.
class ProductNotFoundException extends AppException {
  const ProductNotFoundException([
    super.message = 'Aranan ürün kaydı bulunamadı.',
  ]) : super(code: 'PRODUCT_NOT_FOUND');
}

/// İş kuralı veya alan validasyonu başarısız olduğunda fırlatılır.
class ValidationException extends AppException {
  const ValidationException(super.message) : super(code: 'VALIDATION_ERROR');
}

class PermissionException extends AppException {
  const PermissionException()
    : super('Bu işlem için yetkiniz yok.', code: 'PERMISSION_DENIED');
}

/// Veritabanı katmanında beklenmeyen bir işlem hatası oluştuğunda fırlatılır.
class DatabaseOperationException extends AppException {
  const DatabaseOperationException(super.message) : super(code: 'DB_ERROR');
}
