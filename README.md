# Stok Takip Uygulaması (Flutter + SQLite Offline-First)

**Yazılım Kalitesi ve Sınaması** dersi kapsamında 4 kişilik ekip tarafından geliştirilen, tamamen yerel (**Offline-First**) çalışan **Flutter + SQLite** tabanlı stok takip uygulamasıdır.

---

## 1. Proje Özeti ve Mimari

Uygulama, internet bağlantısına ihtiyaç duymadan küçük ve orta ölçekli işletmelerin ürün, kategori, tedarikçi ve stok hareketlerini yönetmesini hedefler.

- **Mimari Yaklaşım:** Feature-First (özellik odaklı katmanlı mimari)
- **Durum Yönetimi:** `provider` (`ChangeNotifier`)
- **Yerel Veritabanı:** SQLite (`sqflite` mobil + `sqflite_common_ffi` Windows/Linux/macOS masaüstü)
- **Veri Bütünlüğü:** Her bağlantıda `PRAGMA foreign_keys = ON` etkinleştirilir; 5 ilişkisel tablo (`users`, `categories`, `suppliers`, `products`, `stock_movements`) `CHECK` ve `FOREIGN KEY ... ON DELETE RESTRICT` kısıtlarıyla korunur.
- **Soft-Delete Politikası:** Stok hareketi bulunan ürünler geçmiş kayıtları korumak amacıyla fiziksel olarak silinmez, `is_deleted = 1` ile mantıksal olarak pasife alınır; hiç hareketi olmayan ürünler fiziksel olarak silinir.
- **Test Edilebilirlik:** Tüm sınır değer validatörleri saf fonksiyonlar olarak ayrıştırılmıştır (`AppValidators`), arayüz bileşenleri sabit `ValueKey` tanımları (`AppKeys`) ile işaretlenmiştir ve SQLite katmanı izole in-memory test veritabanlarını (`DatabaseHelper.openTestDatabase()`) destekler.

---

## 2. Gereksinimler

Projeyi yerel ortamınızda derlemek ve çalıştırmak için aşağıdaki araçların kurulu olması gerekir:

| Bileşen | Sürüm / Gereksinim |
| :--- | :--- |
| **Flutter SDK** | `3.44.7` (stable kanal) veya uyumlu güncel sürüm |
| **Dart SDK** | Flutter ile gelen `3.12.2` veya uyumlu `3.x` sürümü |
| **Git** | Güncel sürüm |
| **Windows Masaüstü Derleme** | Visual Studio 2022 (veya üstü) — **Desktop development with C++** iş yükü (CMake ve Windows SDK dahil) |
| **Android Derleme** | Android Studio, Android SDK Platform 36, Android SDK Command-line Tools ve en az JDK 17 |

Kurulum öncesi ortam sağlığını doğrulamak için:

```bash
flutter doctor -v
```

---

## 3. Kurulum Adımları

1. Teslim arşivini açın ve `kaynak_kod/` klasörüne geçin. Git üzerinden aldıysanız
   `pubspec.yaml` dosyasının bulunduğu dizini kullanın.

2. Bağımlılıkları yükleyin:

   ```bash
   flutter pub get
   ```

3. Statik analiz ve testleri çalıştırarak kurulumun sorunsuz olduğunu doğrulayın:

   ```bash
   dart analyze --fatal-infos
   flutter test
   ```

---

## 4. Çalıştırma Komutları

- **Windows Masaüstü:**

  ```bash
  flutter run -d windows
  ```

- **Android (bağlı cihaz veya açık emülatör):**

  ```bash
  flutter devices
  flutter run -d <android-cihaz-kimliği>
  ```

- **Tüm Birim ve Widget Testleri:**

  ```bash
  flutter test
  ```

- **Kod Kalitesi / Statik Analiz:**

  ```bash
  flutter analyze
  # Dizin yolunda Türkçe karakter varsa alternatif:
  dart analyze
  ```

---

İlk giriş ve örnek veri adımları [kullanım kılavuzunda](docs/kullanim_kilavuzu.md),
kabul ölçütleri [gereksinim listesinde](docs/gereksinim_listesi.md) yer alır.
Kurulumdan sonra uygulama çevrimdışı çalışır. Bağımlılıkların ve derleme
araçlarının ilk kurulumu için internet bağlantısı gerekir.

Windows paketi için `flutter build windows --release` komutunu çalıştırın ve
`build/windows/x64/runner/Release/` klasörünün tamamını dağıtın. Android için
`flutter build apk --release` komutu, `build/app/outputs/flutter-apk/app-release.apk`
dosyasını üretir.

## 5. Proje Klasör Yapısı ve 4 Kişilik Görev Özeti

```text
lib/
├── core/
│   ├── constants/
│   │   └── app_keys.dart            # Otomatik testler için sabit ValueKey tanımları
│   ├── errors/
│   │   └── app_exception.dart       # Özel hata sınıfları (DuplicateSkuException vb.)
│   ├── utils/
│   │   └── app_formatters.dart      # Ortak TL, tarih ve Türkçe metin formatlayıcıları
│   └── validators/
│       └── app_validators.dart      # Sınır değer / denklik payı validatörleri
├── data/
│   ├── db/
│   │   └── database_helper.dart     # Singleton SQLite yöneticisi ve 5 tablo şeması
│   └── models/
│       ├── user_model.dart
│       ├── category_model.dart
│       ├── supplier_model.dart
│       ├── product_model.dart
│       └── stock_movement_model.dart
├── features/
│   ├── products/                    # [Kişi 1] Ürün Yönetimi CRUD modülü
│   │   ├── data/
│   │   │   └── product_repository.dart
│   │   ├── providers/
│   │   │   └── product_provider.dart
│   │   └── presentation/
│   │       ├── screens/
│   │       │   ├── product_list_screen.dart
│   │       │   ├── product_form_screen.dart
│   │       │   └── product_detail_screen.dart
│   │       └── widgets/
│   │           └── stock_status_badge.dart
│   ├── stock_movements/             # [Kişi 2] Stok Giriş / Çıkış / Sayım Hareketleri
│   ├── dashboard_reports/           # [Kişi 3] Özet Gösterge Paneli, Grafikler ve CSV Raporları
│   └── auth_master_data/            # [Kişi 4] Giriş/Rol Yönetimi, Kategori/Tedarikçi CRUD ve Testler
└── main.dart

test/
├── validators_test.dart             # Sınır değer validatör birim testleri
├── product_repository_test.dart     # In-memory SQLite CRUD, SKU, soft/hard delete ve filtre testleri
├── inventory_workflow_test.dart     # Yerel giriş, stok hareketleri, yetkiler, rapor ve geçiş testleri
├── app_workflow_test.dart           # Girişten stok çıkışına kadar gerçek uygulama ekranları
└── widget_test.dart                 # Ürün ekranları, rol görünürlüğü ve boş referans veri widget testleri
```

### Ekip Görev Dağılımı

| Ekip Üyesi | Sorumlu Olduğu Modül / Kapsam |
| :--- | :--- |
| **Kişi 1** | Proje iskeleti, `pubspec.yaml` bağımlılıkları, SQLite `DatabaseHelper` (5 tablo şeması), ortak veri modelleri, `AppValidators`, `AppKeys`, Ürün Yönetimi CRUD modülü (`lib/features/products/`), birim testler ve `README.md`. |
| **Kişi 2** | Stok Hareketleri modülü (`lib/features/stock_movements/`): Stok giriş (`IN`), çıkış (`OUT`), düzeltme (`ADJUST`) işlemleri ve hareket geçmişi. |
| **Kişi 3** | Gösterge Paneli ve Raporlama (`lib/features/dashboard_reports/`): Kritik stok özeti, `fl_chart` grafikleri ve `csv` / `path_provider` ile dışa aktarma. |
| **Kişi 4** | Kimlik Doğrulama, Ana Veri Yönetimi ve Otomasyon (`lib/features/auth_master_data/`): Kullanıcı girişi, `admin`/`staff` rol entegrasyonu, kategori/tedarikçi CRUD ekranları ve `AppKeys` üzerinden uçtan uca widget/entegrasyon testleri. |

---

## 6. Sık Karşılaşılan Kurulum Sorunları ve Çözümleri

### 1. Windows / Masaüstünde `sqflite_common_ffi` veya `sqlite3.dll` Hatası
- Masaüstü ortamlarında `sqflite` doğrudan desteklenmediği için uygulama başlangıcında `DatabaseHelper.initDatabaseFactory()` çağrısı `sqfliteFfiInit()` ve `databaseFactory = databaseFactoryFfi` ayarını yapar.
- Windows'ta `sqlite3.dll` yüklenemiyorsa Visual Studio'nun **Desktop development with C++** bileşeninin kurulu olduğundan emin olun ve şu komutla temiz yeniden derleme yapın:

  ```bash
  flutter clean
  flutter pub get
  flutter run -d windows
  ```

### 2. `flutter doctor` Eksik Araç veya Lisans Uyarıları
- Android lisansları onaylanmadıysa:

  ```bash
  flutter doctor --android-licenses
  ```

- Windows masaüstü derleme için Visual Studio C++ araç takımı eksik görünüyorsa Visual Studio Installer üzerinden **Desktop development with C++** paketini ekleyin.

### 3. Bağımlılık veya Derleme Önbelleği Bozulması
- Paket güncellemesi veya dal (branch) değişimi sonrasında beklenmeyen derleme hataları alınırsa önbelleği temizleyin:

  ```bash
  flutter clean
  flutter pub get
  ```

### 4. Türkçe Karakter İçeren Dizin Adlarında `flutter analyze` Hatası
- Proje yolu `ı`, `ş`, `ğ` gibi ASCII dışı karakterler içeriyorsa (ör. `yazılım kalitesi`), bazı Flutter sürümlerinde `flutter analyze` LSP protokolünde `FormatException` verebilir.
- **Çözüm:** Analiz için `dart analyze` komutunu çalıştırın veya projeyi yalnızca İngilizce karakterler içeren bir klasöre (ör. `C:\dev\stok_takip`) klonlayın.
