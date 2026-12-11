import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:stok_takip/core/constants/app_keys.dart';
import 'package:stok_takip/core/errors/app_exception.dart';
import 'package:stok_takip/data/models/category_model.dart';
import 'package:stok_takip/data/models/product_model.dart';
import 'package:stok_takip/data/models/supplier_model.dart';
import 'package:stok_takip/features/products/data/product_repository.dart';
import 'package:stok_takip/features/products/presentation/screens/product_detail_screen.dart';
import 'package:stok_takip/features/products/presentation/screens/product_form_screen.dart';
import 'package:stok_takip/features/products/presentation/screens/product_list_screen.dart';
import 'package:stok_takip/features/products/presentation/widgets/stock_status_badge.dart';
import 'package:stok_takip/features/products/providers/product_provider.dart';

class _FakeProductRepository extends ProductRepository {
  _FakeProductRepository({
    List<ProductModel>? products,
    List<CategoryModel>? categories,
    List<SupplierModel>? suppliers,
    this.deleteResult = ProductDeleteResult.hardDeleted,
    this.throwDuplicateOnInsert = false,
    this.referenceLoadDelay = Duration.zero,
  }) : _products = List<ProductModel>.from(products ?? <ProductModel>[]),
       _categories = List<CategoryModel>.from(categories ?? <CategoryModel>[]),
       _suppliers = List<SupplierModel>.from(suppliers ?? <SupplierModel>[]);

  final List<ProductModel> _products;
  final List<CategoryModel> _categories;
  final List<SupplierModel> _suppliers;
  final ProductDeleteResult deleteResult;
  final bool throwDuplicateOnInsert;
  final Duration referenceLoadDelay;

  int updateCallCount = 0;
  int deleteCallCount = 0;

  @override
  Future<List<ProductModel>> getActiveProducts({
    String? searchQuery,
    int? categoryId,
    StockStatus? status,
  }) async {
    return _products.where((p) {
      if (searchQuery != null && searchQuery.trim().isNotEmpty) {
        final q = searchQuery.trim().toLowerCase();
        if (!p.name.toLowerCase().contains(q) &&
            !p.sku.toLowerCase().contains(q)) {
          return false;
        }
      }
      if (categoryId != null && p.categoryId != categoryId) {
        return false;
      }
      if (status != null && p.stockStatus != status) {
        return false;
      }
      return true;
    }).toList();
  }

  @override
  Future<ProductModel?> getProductById(int id) async {
    for (final p in _products) {
      if (p.id == id) return p;
    }
    return null;
  }

  @override
  Future<int> insertProduct(ProductModel product) async {
    if (throwDuplicateOnInsert) {
      throw DuplicateSkuException(product.sku.toUpperCase());
    }
    final newId = _products.length + 1;
    _products.add(product.copyWith(id: newId));
    return newId;
  }

  @override
  Future<int> updateProduct(
    ProductModel product, {
    bool preserveStock = false,
  }) async {
    updateCallCount++;
    final idx = _products.indexWhere((p) => p.id == product.id);
    if (idx >= 0) {
      _products[idx] = product;
    }
    return 1;
  }

  @override
  Future<ProductDeleteResult> deleteProduct(int id) async {
    deleteCallCount++;
    _products.removeWhere((p) => p.id == id);
    return deleteResult;
  }

  @override
  Future<List<CategoryModel>> getCategories() async {
    if (referenceLoadDelay > Duration.zero) {
      await Future<void>.delayed(referenceLoadDelay);
    }
    return _categories;
  }

  @override
  Future<List<SupplierModel>> getSuppliers() async {
    if (referenceLoadDelay > Duration.zero) {
      await Future<void>.delayed(referenceLoadDelay);
    }
    return _suppliers;
  }
}

void main() {
  final sampleProduct = ProductModel(
    id: 1,
    sku: 'ELK-001',
    name: 'Kablosuz Mouse',
    categoryId: 1,
    supplierId: 1,
    unitPrice: 250.0,
    currentStock: 4,
    minStockLevel: 5,
    createdAt: DateTime(2026, 5, 1, 10, 0),
    categoryName: 'Elektronik',
    supplierName: 'Demo Tedarik',
  );

  Widget wrapWithProvider(ProductProvider provider, Widget child) {
    return ChangeNotifierProvider<ProductProvider>.value(
      value: provider,
      child: MaterialApp(home: child),
    );
  }

  testWidgets('StockStatusBadge tüm durum etiketlerini gösterir', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: <Widget>[
              StockStatusBadge(status: StockStatus.normal),
              StockStatusBadge(status: StockStatus.critical),
              StockStatusBadge(status: StockStatus.outOfStock),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Normal'), findsOneWidget);
    expect(find.text('Kritik'), findsOneWidget);
    expect(find.text('Tükendi'), findsOneWidget);
  });

  testWidgets('ProductListScreen admin ve staff rol görünürlüğünü uygular', (
    tester,
  ) async {
    final repo = _FakeProductRepository(
      products: <ProductModel>[sampleProduct],
      categories: const <CategoryModel>[
        CategoryModel(id: 1, name: 'Elektronik'),
      ],
      suppliers: const <SupplierModel>[
        SupplierModel(id: 1, name: 'Demo Tedarik'),
      ],
    );

    final adminProvider = ProductProvider(repository: repo);
    await tester.pumpWidget(
      wrapWithProvider(adminProvider, const ProductListScreen(isAdmin: true)),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(AppKeys.addProductFab), findsOneWidget);
    expect(find.byKey(AppKeys.productSearchField), findsOneWidget);
    expect(find.byKey(AppKeys.productCategoryFilter), findsOneWidget);
    expect(find.byKey(AppKeys.productStatusFilterAll), findsOneWidget);
    expect(find.byKey(AppKeys.productStatusFilterNormal), findsOneWidget);
    expect(find.byKey(AppKeys.productStatusFilterCritical), findsOneWidget);
    expect(find.byKey(AppKeys.productStatusFilterOut), findsOneWidget);
    expect(find.text('Kablosuz Mouse'), findsOneWidget);

    final staffProvider = ProductProvider(repository: repo);
    await tester.pumpWidget(
      wrapWithProvider(
        staffProvider,
        const ProductListScreen(key: ValueKey<String>('staff'), isAdmin: false),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(AppKeys.addProductFab), findsNothing);
    expect(find.text('Kablosuz Mouse'), findsOneWidget);
  });

  testWidgets('ProductListScreen anlık arama filtresini uygular', (
    tester,
  ) async {
    final repo = _FakeProductRepository(
      products: <ProductModel>[
        sampleProduct,
        sampleProduct.copyWith(
          id: 2,
          sku: 'OFS-999',
          name: 'A4 Fotokopi Kağıdı',
        ),
      ],
      categories: const <CategoryModel>[
        CategoryModel(id: 1, name: 'Elektronik'),
      ],
      suppliers: const <SupplierModel>[
        SupplierModel(id: 1, name: 'Demo Tedarik'),
      ],
    );
    final provider = ProductProvider(repository: repo);

    await tester.pumpWidget(
      wrapWithProvider(provider, const ProductListScreen(isAdmin: true)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Kablosuz Mouse'), findsOneWidget);
    expect(find.text('A4 Fotokopi Kağıdı'), findsOneWidget);

    await tester.enterText(find.byKey(AppKeys.productSearchField), 'OFS-999');
    await tester.pumpAndSettle();

    expect(find.text('Kablosuz Mouse'), findsNothing);
    expect(find.text('A4 Fotokopi Kağıdı'), findsOneWidget);
  });

  testWidgets('ProductDetailScreen staff için düzenle/sil butonlarını gizler', (
    tester,
  ) async {
    final repo = _FakeProductRepository(
      products: <ProductModel>[sampleProduct],
    );
    final provider = ProductProvider(repository: repo);

    await tester.pumpWidget(
      wrapWithProvider(
        provider,
        ProductDetailScreen(
          productId: 1,
          initialProduct: sampleProduct,
          isAdmin: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(AppKeys.editProductButton), findsOneWidget);
    expect(find.byKey(AppKeys.deleteProductButton), findsOneWidget);

    await tester.pumpWidget(
      wrapWithProvider(
        provider,
        ProductDetailScreen(
          productId: 1,
          initialProduct: sampleProduct,
          isAdmin: false,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(AppKeys.editProductButton), findsNothing);
    expect(find.byKey(AppKeys.deleteProductButton), findsNothing);
  });

  testWidgets('ProductFormScreen kategori/tedarikçi yoksa çökmeden uyarı gösterir', (
    tester,
  ) async {
    final emptyRepo = _FakeProductRepository();
    final provider = ProductProvider(repository: emptyRepo);

    await tester.pumpWidget(
      wrapWithProvider(provider, const ProductFormScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('kategori ve tedarikçi'), findsOneWidget);
    expect(find.byKey(AppKeys.productNameField), findsOneWidget);
    expect(find.byKey(AppKeys.saveProductButton), findsOneWidget);
  });

  testWidgets('ProductFormScreen düzenleme modunda asenkron yüklenen dropdown ile kaydeder', (
    tester,
  ) async {
    final repo = _FakeProductRepository(
      products: <ProductModel>[sampleProduct],
      categories: const <CategoryModel>[
        CategoryModel(id: 1, name: 'Elektronik'),
      ],
      suppliers: const <SupplierModel>[
        SupplierModel(id: 1, name: 'Demo Tedarik'),
      ],
      referenceLoadDelay: const Duration(milliseconds: 20),
    );
    final provider = ProductProvider(repository: repo);

    await tester.pumpWidget(
      wrapWithProvider(provider, ProductFormScreen(product: sampleProduct)),
    );
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();

    expect(find.text('Elektronik'), findsOneWidget);
    expect(find.text('Demo Tedarik'), findsOneWidget);

    await tester.ensureVisible(find.byKey(AppKeys.saveProductButton));
    await tester.tap(find.byKey(AppKeys.saveProductButton));
    await tester.pumpAndSettle();

    expect(repo.updateCallCount, 1);
  });

  testWidgets('ProductFormScreen DuplicateSkuException hatasını formda ve SnackBar ile gösterir', (
    tester,
  ) async {
    final repo = _FakeProductRepository(
      categories: const <CategoryModel>[
        CategoryModel(id: 1, name: 'Elektronik'),
      ],
      suppliers: const <SupplierModel>[
        SupplierModel(id: 1, name: 'Demo Tedarik'),
      ],
      throwDuplicateOnInsert: true,
    );
    final provider = ProductProvider(repository: repo);
    await provider.loadReferenceData();

    await tester.pumpWidget(
      wrapWithProvider(provider, const ProductFormScreen()),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(AppKeys.productNameField), 'Yeni Ürün');
    await tester.enterText(find.byKey(AppKeys.productSkuField), 'ELK-001');

    await tester.tap(find.byKey(AppKeys.productCategoryDropdown));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Elektronik').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(AppKeys.productSupplierDropdown));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Demo Tedarik').last);
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(AppKeys.productPriceField), '99.90');
    await tester.enterText(find.byKey(AppKeys.productStockField), '10');
    await tester.enterText(find.byKey(AppKeys.productMinStockField), '2');

    await tester.ensureVisible(find.byKey(AppKeys.saveProductButton));
    await tester.tap(find.byKey(AppKeys.saveProductButton));
    await tester.pumpAndSettle();

    expect(find.textContaining('zaten kayıtlı'), findsWidgets);
    expect(provider.errorMessage, isNull);
  });

  testWidgets('ProductListScreen stok durumu filtre chip seçimleriyle listeyi filtreler', (
    tester,
  ) async {
    final repo = _FakeProductRepository(
      products: <ProductModel>[
        sampleProduct.copyWith(id: 1, name: 'Normal Ürün', currentStock: 20, minStockLevel: 5),
        sampleProduct.copyWith(id: 2, name: 'Kritik Ürün', currentStock: 3, minStockLevel: 5),
        sampleProduct.copyWith(id: 3, name: 'Tükenen Ürün', currentStock: 0, minStockLevel: 5),
      ],
      categories: const <CategoryModel>[
        CategoryModel(id: 1, name: 'Elektronik'),
      ],
      suppliers: const <SupplierModel>[
        SupplierModel(id: 1, name: 'Demo Tedarik'),
      ],
    );
    final provider = ProductProvider(repository: repo);

    await tester.pumpWidget(
      wrapWithProvider(provider, const ProductListScreen(isAdmin: true)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(AppKeys.productStatusFilterOut));
    await tester.pumpAndSettle();
    expect(find.text('Tükenen Ürün'), findsOneWidget);
    expect(find.text('Normal Ürün'), findsNothing);

    await tester.tap(find.byKey(AppKeys.productStatusFilterCritical));
    await tester.pumpAndSettle();
    expect(find.text('Kritik Ürün'), findsOneWidget);
    expect(find.text('Tükenen Ürün'), findsNothing);

    await tester.tap(find.byKey(AppKeys.productStatusFilterNormal));
    await tester.pumpAndSettle();
    expect(find.text('Normal Ürün'), findsOneWidget);
    expect(find.text('Kritik Ürün'), findsNothing);

    await tester.tap(find.byKey(AppKeys.productStatusFilterAll));
    await tester.pumpAndSettle();
    expect(find.text('Normal Ürün'), findsOneWidget);
    expect(find.text('Kritik Ürün'), findsOneWidget);
    expect(find.text('Tükenen Ürün'), findsOneWidget);
  });

  testWidgets('ProductDetailScreen silme onay diyaloğu ve soft-delete SnackBar bildirimi', (
    tester,
  ) async {
    final repo = _FakeProductRepository(
      products: <ProductModel>[sampleProduct],
      deleteResult: ProductDeleteResult.softDeleted,
    );
    final provider = ProductProvider(repository: repo);

    await tester.pumpWidget(
      ChangeNotifierProvider<ProductProvider>.value(
        value: provider,
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => ProductDetailScreen(
                        productId: 1,
                        initialProduct: sampleProduct,
                        isAdmin: true,
                      ),
                    ),
                  );
                },
                child: const Text('Detaya Git'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Detaya Git'));
    await tester.pumpAndSettle();

    // Vazgeç seçeneği silme yapmamalı
    await tester.tap(find.byKey(AppKeys.deleteProductButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(AppKeys.cancelDeleteButton));
    await tester.pumpAndSettle();
    expect(repo.deleteCallCount, 0);

    // Onay seçeneği soft-delete SnackBar göstermeli
    await tester.tap(find.byKey(AppKeys.deleteProductButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(AppKeys.confirmDeleteButton));
    await tester.pumpAndSettle();

    expect(repo.deleteCallCount, 1);
    expect(find.textContaining('pasife alındı'), findsOneWidget);
  });
}
