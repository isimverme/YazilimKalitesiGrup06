import 'package:flutter_test/flutter_test.dart';
import 'package:stok_takip/core/validators/app_validators.dart';

void main() {
  group('AppValidators.validateProductName', () {
    test('null, boş ve yalnızca boşluk karakterlerini reddeder', () {
      expect(AppValidators.validateProductName(null), isNotNull);
      expect(AppValidators.validateProductName(''), isNotNull);
      expect(AppValidators.validateProductName('     '), isNotNull);
      expect(AppValidators.validateProductName('\t\n '), isNotNull);
    });

    test('sınır değerleri: 1, 2, 100, 101 karakter', () {
      expect(AppValidators.validateProductName('A'), isNotNull);
      expect(AppValidators.validateProductName('  A  '), isNotNull);
      expect(AppValidators.validateProductName('AB'), isNull);
      expect(AppValidators.validateProductName('  AB  '), isNull);
      expect(AppValidators.validateProductName('A' * 100), isNull);
      expect(AppValidators.validateProductName('  ${'A' * 100}  '), isNull);
      expect(AppValidators.validateProductName('A' * 101), isNotNull);
    });

    test('Türkçe karakterli geçerli ürün adlarını kabul eder', () {
      expect(
        AppValidators.validateProductName('Şarj Kablosu USB-C (2m)'),
        isNull,
      );
    });
  });

  group('AppValidators.validateSku', () {
    test('null, boş ve yalnızca boşlukları reddeder', () {
      expect(AppValidators.validateSku(null), isNotNull);
      expect(AppValidators.validateSku(''), isNotNull);
      expect(AppValidators.validateSku('   '), isNotNull);
    });

    test('sınır değerleri: 2, 3, 20, 21 karakter', () {
      expect(AppValidators.validateSku('AB'), isNotNull);
      expect(AppValidators.validateSku('ABC'), isNull);
      expect(AppValidators.validateSku('a1-'), isNull);
      expect(AppValidators.validateSku('A' * 20), isNull);
      expect(AppValidators.validateSku('A' * 21), isNotNull);
    });

    test('geçersiz karakterleri reddeder', () {
      expect(AppValidators.validateSku('SKU_001'), isNotNull);
      expect(AppValidators.validateSku('SKU 001'), isNotNull);
      expect(AppValidators.validateSku('SKU@001'), isNotNull);
      expect(AppValidators.validateSku('SKU.001'), isNotNull);
      expect(AppValidators.validateSku('ÜRÜN-01'), isNotNull);
    });

    test('normalizeSku trim ve büyük harf dönüşümü yapar', () {
      expect(AppValidators.normalizeSku('  elk-001  '), 'ELK-001');
    });
  });

  group('AppValidators.validateUnitPrice', () {
    test('null ve boş değerleri reddeder', () {
      expect(AppValidators.validateUnitPrice(null), isNotNull);
      expect(AppValidators.validateUnitPrice(''), isNotNull);
      expect(AppValidators.validateUnitPrice('   '), isNotNull);
    });

    test('sınır değerleri: 0, 0.01, 999999.99, 1000000', () {
      expect(AppValidators.validateUnitPrice('-1'), isNotNull);
      expect(AppValidators.validateUnitPrice('-0.01'), isNotNull);
      expect(AppValidators.validateUnitPrice('0'), isNotNull);
      expect(AppValidators.validateUnitPrice('0.0'), isNotNull);
      expect(AppValidators.validateUnitPrice('0.00'), isNotNull);

      expect(AppValidators.validateUnitPrice('0.01'), isNull);
      expect(AppValidators.validateUnitPrice('1'), isNull);
      expect(AppValidators.validateUnitPrice('125.5'), isNull);
      expect(AppValidators.validateUnitPrice('125.50'), isNull);
      expect(AppValidators.validateUnitPrice('999999.99'), isNull);

      expect(AppValidators.validateUnitPrice('1000000'), isNotNull);
      expect(AppValidators.validateUnitPrice('1000000.00'), isNotNull);
    });

    test('3 ondalık basamak, virgül ve geçersiz metni reddeder', () {
      expect(AppValidators.validateUnitPrice('10.123'), isNotNull);
      expect(AppValidators.validateUnitPrice('0.001'), isNotNull);
      expect(AppValidators.validateUnitPrice('999999.999'), isNotNull);

      final commaError = AppValidators.validateUnitPrice('12,50');
      expect(commaError, isNotNull);
      expect(commaError, contains('nokta'));

      expect(AppValidators.validateUnitPrice('abc'), isNotNull);
      expect(AppValidators.validateUnitPrice('.50'), isNotNull);
      expect(AppValidators.validateUnitPrice('10.'), isNotNull);
    });
  });

  group('AppValidators.validateStock ve validateMinStockLevel', () {
    test('stok sınır değerleri: -1, 0, 100000, 100001 ve ondalık', () {
      expect(AppValidators.validateStock(null), isNotNull);
      expect(AppValidators.validateStock(''), isNotNull);
      expect(AppValidators.validateStock('-1'), isNotNull);

      expect(AppValidators.validateStock('0'), isNull);
      expect(AppValidators.validateStock('500'), isNull);
      expect(AppValidators.validateStock('100000'), isNull);

      expect(AppValidators.validateStock('100001'), isNotNull);
      expect(AppValidators.validateStock('10.5'), isNotNull);
      expect(AppValidators.validateStock('10,5'), isNotNull);
      expect(AppValidators.validateStock('0.0'), isNotNull);
      expect(AppValidators.validateStock('abc'), isNotNull);
    });

    test('kritik stok eşiği sınır değerleri: -1, 0, 100000, 100001', () {
      expect(AppValidators.validateMinStockLevel(null), isNotNull);
      expect(AppValidators.validateMinStockLevel(''), isNotNull);
      expect(AppValidators.validateMinStockLevel('-1'), isNotNull);

      expect(AppValidators.validateMinStockLevel('0'), isNull);
      expect(AppValidators.validateMinStockLevel('100000'), isNull);

      expect(AppValidators.validateMinStockLevel('100001'), isNotNull);
      expect(AppValidators.validateMinStockLevel('5.2'), isNotNull);
      expect(AppValidators.validateMinStockLevel('xyz'), isNotNull);
    });
  });

  group('AppValidators.validateStockMovementQuantity', () {
    test('en az 1 tam sayı kuralını doğrular', () {
      expect(AppValidators.validateStockMovementQuantity(null), isNotNull);
      expect(AppValidators.validateStockMovementQuantity(''), isNotNull);
      expect(AppValidators.validateStockMovementQuantity('-5'), isNotNull);
      expect(AppValidators.validateStockMovementQuantity('0'), isNotNull);
      expect(AppValidators.validateStockMovementQuantity('1.5'), isNotNull);
      expect(AppValidators.validateStockMovementQuantity('1,5'), isNotNull);
      expect(AppValidators.validateStockMovementQuantity('abc'), isNotNull);

      expect(AppValidators.validateStockMovementQuantity('1'), isNull);
      expect(AppValidators.validateStockMovementQuantity('250'), isNull);
    });
  });
}
