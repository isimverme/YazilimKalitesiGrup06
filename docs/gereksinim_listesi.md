# Gereksinim Listesi

## Fonksiyonel gereksinimler

| Kimlik | Kabul ölçütü |
| --- | --- |
| FR-01 | Kullanıcı adı ve şifre ile yerel oturum açılır. Yanlış parola, tanımsız veya pasif kullanıcı reddedilir. Çıkış yapıldığında giriş ekranı açılır. |
| FR-02 | Yönetici tüm işlemlere erişir. Personel ürün, kategori ve raporları görüntüler ve stok girişi veya çıkışı kaydeder. Personel ürün fiyatı veya ana veri değiştiremez, sayım düzeltmesi yapamaz ve ayar araçlarına erişemez. |
| FR-03 | Kullanıcı aktif ürünleri listeler. Ürün detayında SKU, kategori, tedarikçi, birim fiyat, mevcut stok, eşik, stok durumu ve envanter değeri görünür. |
| FR-04 | Yönetici ürün oluşturur veya düzenler. Kırpılmış ürün adı 2–100 karakter olmalıdır. Ürüne mevcut kategori ve tedarikçi atanır. |
| FR-05 | SKU 3–20 karakterden oluşur ve `A–Z`, `0–9` ile tireyi kabul eder. Girdi kırpılıp büyük harfe çevrilir. Pasif ürünler dahil aynı SKU ikinci kez kullanılamaz. |
| FR-06 | Birim fiyat 0.01–999999.99 aralığında ve en çok 2 ondalık basamaklıdır. Fiyat girişinde ondalık ayırıcı noktadır. İlk stok ve kritik eşik 0–100000 arası tam sayılardır. |
| FR-07 | Yönetici ürünü silebilir. Hareketi olan ürün pasife alınır ve hareketleri raporlara dahil kalır. Hareketi olmayan ürün fiziksel olarak silinir. |
| FR-08 | Ürün adı veya SKU ile anlık arama yapılabilir. Kategori ve stok durumu filtreleri aramayla birlikte uygulanabilir. |
| FR-09 | Stok giriş miktarı en az 1 tam sayı olmalıdır. Giriş sonrasında stok 100000 adedi aşamaz. |
| FR-10 | Stok çıkış miktarı en az 1 tam sayı olmalı ve mevcut stoku aşmamalıdır. Mevcut stok kadar çıkış, ürünü Tükendi durumuna getirir. |
| FR-11 | Yönetici sayım sonucunu 0–100000 arası tam sayı olarak girer. Boşluklardan oluşan veya boş açıklama reddedilir. Kayıtta mutlak stok farkı, önceki ve yeni stok yer alır. |
| FR-12 | Stok miktarı ve hareket kaydı tek SQLite işlemiyle yazılır. İşlem başarısız olursa iki değişiklik de geri alınır. |
| FR-13 | Ürün durumu stok 0 ise Tükendi, stok pozitif ve eşik altında veya eşiğe eşitse Kritik, stok eşiğin üstündeyse Normal olarak gösterilir. Kritik stok ekranı ve özeti stok miktarı eşiğe eşit veya altında olan aktif ürünleri, tükenenler dahil, gösterir. |
| FR-14 | Ürün hareket geçmişinde giriş, çıkış ve düzeltmeler yeni kayıttan eskiye listelenir. Her kayıtta tarih, kullanıcı, önceki ve yeni stok ile varsa açıklama görünür. |
| FR-15 | Yönetici kategori ve tedarikçi ekler, düzenler ve silebilir. Bağlı aktif ürünü olan kayıtların silinmesi engellenir. Yalnızca arşivlenmiş ürünlerin kullandığı kayıtlar seçim listelerinden kaldırılır ve geçmişte korunur. |
| FR-16 | Panel aktif ürün çeşidi, toplam stok, birim fiyat ile stok çarpımlarının toplamı ve kritik ürün sayısını verir. Son 5 stok hareketi en yeniden eskiye gösterilir. |
| FR-17 | Panel, kategorilerin stok adedi ve envanter değeri dağılımını ve bugün dahil son 7 takvim gününün giriş/çıkış miktarlarını grafikle gösterir. |
| FR-18 | Rapor başlangıç ve bitiş tarihleri (iki gün de dahil), işlem türü ve kategori ile filtrelenir. Güncel stok raporu hareket filtresi seçildiğinde eşleşen aktif ürünlerin güncel stoklarını gösterir. |
| FR-19 | Görüntülenen hareket veya stok raporu aynı filtrelerle UTF-8 CSV dosyasına kaydedilebilir. |
| FR-20 | Yönetici örnek kategorileri, tedarikçileri, 15 ürünü ve hareketlerini yükleyebilir. Tekrar çalıştırma aynı SKU kayıtlarını çoğaltmaz. Onaylı sıfırlama envanter verilerini siler ve yerel kullanıcıları korur. |

## Fonksiyonel olmayan gereksinimler

| Kimlik | Kabul ölçütü |
| --- | --- |
| NFR-01 | Kurulumdan sonra giriş, veri yönetimi, panel ve raporlar ağ bağlantısı olmadan çalışır. Uygulama sunucu veya API anahtarı gerektirmez. |
| NFR-02 | Mobilde `sqflite`, Windows masaüstünde `sqflite_common_ffi` kullanılır. SQLite yabancı anahtar denetimi her bağlantıda etkindir. Sürüm 1 kayıtları sürüm 2’ye taşınır. |
| NFR-03 | Yerel parolalar tuzlu PBKDF2-HMAC-SHA256 özetiyle doğrulanır. Kritik yazma işlemlerinde rol kontrolü yapılır. |
| NFR-04 | Ekranlar Türkçedir. Geçersiz giriş, boş sonuç ve veri yükleme hatası arayüzde gösterilir. Temel form alanları sabit `ValueKey` değerleriyle test edilebilir. |
| NFR-05 | Ürün sınırları, stok geçişleri, geri alma ve rol davranışı birim veya widget testleriyle kapsanır. `dart analyze --fatal-infos` ve `flutter test` doğrulama komutlarıdır. |
| NFR-06 | Kurulum, kullanım ve gereksinim belgeleri kaynakla teslim edilir. Arşivden çıkartılan proje Windows veya Android için README adımlarıyla hazırlanabilir. |
