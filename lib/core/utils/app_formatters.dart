import 'package:intl/intl.dart';

/// Uygulama genelinde ortak kullanılan para birimi, tarih ve Türkçe metin
/// formatlama yardımcıları.
abstract final class AppFormatters {
  static final NumberFormat _currencyFormat = NumberFormat.currency(
    locale: 'tr_TR',
    symbol: '₺',
    decimalDigits: 2,
  );

  static final DateFormat _dateTimeFormat = DateFormat('dd.MM.yyyy HH:mm');

  /// Tutarı Türk Lirası biçiminde formatlar (örn. `₺1.250,50`).
  static String currency(double value) => _currencyFormat.format(value);

  /// Tarihi gün.ay.yıl saat:dakika biçiminde formatlar (örn. `11.12.2026 21:00`).
  static String dateTime(DateTime value) => _dateTimeFormat.format(value);

  /// Türkçe büyük/küçük harf kurallarına uygun küçük harfe dönüştürür.
  ///
  /// Dart'ın varsayılan `toLowerCase()` metodu `I` -> `i` ve `İ` -> `i\u0307`
  /// ürettiği için Türkçe arama eşleşmelerini bozar; bu yardımcı `İ -> i` ve
  /// `I -> ı` dönüşümlerini doğru uygular.
  static String turkishLowerCase(String input) {
    final buffer = StringBuffer();
    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      switch (ch) {
        case 'İ':
          buffer.write('i');
        case 'I':
          buffer.write('ı');
        case 'Ş':
          buffer.write('ş');
        case 'Ğ':
          buffer.write('ğ');
        case 'Ü':
          buffer.write('ü');
        case 'Ö':
          buffer.write('ö');
        case 'Ç':
          buffer.write('ç');
        default:
          buffer.write(ch.toLowerCase());
      }
    }
    return buffer.toString();
  }
}
