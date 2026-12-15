# Stok Takip Kullanım Kılavuzu

## 1. Giriş

| Rol | Kullanıcı adı | Şifre |
| --- | --- | --- |
| Yönetici | `admin` | `Admin123!` |
| Personel | `staff` | `Staff123!` |

Yönetici ürünleri, kategorileri, tedarikçileri ve ayarları yönetebilir. Personel ürünleri ve kategorileri görüntüleyebilir, stok girişi ve çıkışı yapabilir ve raporları inceleyebilir. Rol değiştirmek için sağ üstteki **Çıkış yap** simgesini kullanın.

![Stok Takip giriş ekranı](gorseller/giris.png)

## 2. Örnek veriyi yükleyin veya ürün oluşturun

1. Yönetici olarak **Ayarlar → Örnek (Demo) Veri Yükle** seçeneğini açın. Ana ekrana döndüğünüzde 15 örnek ürün, envanter grafikleri ve son hareketler görünür.
2. Kendi verinizi girmek için **Kategoriler** ve **Tedarikçiler** ekranlarından en az birer kayıt ekleyin.
3. **Ürünler → Yeni Ürün Ekle** ile ürün adını, SKU'yu, kategori ve tedarikçiyi, birim fiyatı, ilk stok miktarını ve kritik eşiği kaydedin. Birim fiyat için `125.50` biçimini kullanın.
4. Ürün listesinde ad veya SKU arayın. Kategori ya da stok durumu filtresini kullanın. Düzenleme ve silme işlemleri ürün detayındaki simgelerdedir.

![Yönetici panelinde örnek envanter ve stok grafikleri](gorseller/envanter_ozeti.png)

## 3. Hareket kaydedin ve kritik stoku kontrol edin

1. Bir ürünü açıp **Stok işlemi** seçeneğine dokunun.
2. **Stok girişi** veya **Stok çıkışı** seçin ve pozitif bir tam sayı girin. Çıkış miktarı mevcut stoku, giriş sonrası stok 100000 adedi aşamaz.
3. Sayım yapan yönetici **Sayım düzeltmesi** seçip sayılan **yeni stok** adedini ve açıklamayı girer.
4. Kaydı **Hareket geçmişi** içinde kontrol edin. **Kritik stoklar** ekranında eşiğe ulaşan ve tükenen ürünler görünür. Stok eşik üstüne çıktığında ürün bu listeden kalkar.

![Ürün için stok çıkışı formu](gorseller/stok_cikisi.png)

## 4. Rapor oluşturun

1. Ana ekrandan **Raporlar**'ı açın. **Hareketler** veya **Güncel stok** görünümünü seçin.
2. Tarih aralığını, işlem türünü ya da kategoriyi seçin. Güncel stok görünümünde tarih veya işlem filtresi, eşleşen hareketi bulunan aktif ürünleri getirir.
3. **CSV dışa aktar**'a dokunun. Windows'ta dosya Belgeler dizinindeki `stok_takip_raporlari` klasörüne kaydedilir. Android'de dosya konumunu açılan kaydetme ekranından seçin.

![Hareket raporu ve CSV dışa aktarma seçeneği](gorseller/raporlar.png)

## 5. Örnek senaryoyu sıfırlayın

Yönetici **Ayarlar → Veritabanını Sıfırla** seçeneğini onayladığında ürünler, kategoriler, tedarikçiler ve stok hareketleri silinir. Kullanıcı hesapları kalır. Yeni bir deneme için örnek veriyi tekrar yükleyebilirsiniz.
