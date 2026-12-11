import 'package:flutter/foundation.dart';

import '../../../core/errors/app_exception.dart';
import '../../../data/models/category_model.dart';
import '../../../data/models/product_model.dart';
import '../../../data/models/supplier_model.dart';
import '../data/product_repository.dart';

/// Ürün listesi, arama/filtreleme ve CRUD işlemlerinin durum yönetimi.
class ProductProvider extends ChangeNotifier {
  ProductProvider({ProductRepository? repository})
    : _repository = repository ?? ProductRepository();

  final ProductRepository _repository;

  List<ProductModel> _products = <ProductModel>[];
  List<CategoryModel> _categories = <CategoryModel>[];
  List<SupplierModel> _suppliers = <SupplierModel>[];

  bool _isLoading = false;
  String? _errorMessage;

  String _searchQuery = '';
  int? _selectedCategoryId;
  StockStatus? _selectedStockStatus;

  int _loadRequestId = 0;
  bool _isDisposed = false;

  List<ProductModel> get products => List<ProductModel>.unmodifiable(_products);
  List<CategoryModel> get categories =>
      List<CategoryModel>.unmodifiable(_categories);
  List<SupplierModel> get suppliers =>
      List<SupplierModel>.unmodifiable(_suppliers);

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  String get searchQuery => _searchQuery;
  int? get selectedCategoryId => _selectedCategoryId;
  StockStatus? get selectedStockStatus => _selectedStockStatus;

  bool get hasActiveFilters =>
      _searchQuery.trim().isNotEmpty ||
      _selectedCategoryId != null ||
      _selectedStockStatus != null;

  /// Kategorileri, tedarikçileri ve aktif ürünleri başlangıçta yükler.
  Future<void> initialize() async {
    _setLoading(true);
    _errorMessage = null;
    try {
      final results = await Future.wait<Object>(<Future<Object>>[
        _repository.getCategories(),
        _repository.getSuppliers(),
        _repository.getActiveProducts(
          searchQuery: _searchQuery,
          categoryId: _selectedCategoryId,
          status: _selectedStockStatus,
        ),
      ]);
      _categories = results[0] as List<CategoryModel>;
      _suppliers = results[1] as List<SupplierModel>;
      _products = results[2] as List<ProductModel>;
    } catch (e) {
      _errorMessage = _extractErrorMessage(e);
    } finally {
      _setLoading(false);
    }
  }

  /// Kategori ve tedarikçi referans listelerini yeniler.
  Future<void> loadReferenceData() async {
    try {
      final results = await Future.wait<Object>(<Future<Object>>[
        _repository.getCategories(),
        _repository.getSuppliers(),
      ]);
      _categories = results[0] as List<CategoryModel>;
      _suppliers = results[1] as List<SupplierModel>;
      _safeNotifyListeners();
    } catch (e) {
      _errorMessage = _extractErrorMessage(e);
      _safeNotifyListeners();
    }
  }

  /// Aktif filtrelerle ürün listesini veritabanından yükler.
  Future<void> loadProducts({bool showLoading = true}) async {
    final requestId = ++_loadRequestId;
    if (showLoading) {
      _setLoading(true);
    }
    _errorMessage = null;

    try {
      final fetched = await _repository.getActiveProducts(
        searchQuery: _searchQuery,
        categoryId: _selectedCategoryId,
        status: _selectedStockStatus,
      );
      if (requestId != _loadRequestId) {
        return;
      }
      _products = fetched;
    } catch (e) {
      if (requestId != _loadRequestId) {
        return;
      }
      _errorMessage = _extractErrorMessage(e);
    } finally {
      if (requestId == _loadRequestId) {
        _isLoading = false;
        _safeNotifyListeners();
      }
    }
  }

  /// Arama metnini günceller ve listeyi anlık olarak filtreler.
  Future<void> setSearchQuery(String query) async {
    if (_searchQuery == query) {
      return;
    }
    _searchQuery = query;
    _safeNotifyListeners();
    await loadProducts(showLoading: false);
  }

  /// Kategori filtresini günceller ve listeyi yeniler.
  Future<void> setCategoryFilter(int? categoryId) async {
    if (_selectedCategoryId == categoryId) {
      return;
    }
    _selectedCategoryId = categoryId;
    await loadProducts();
  }

  /// Stok durumu filtresini günceller ve listeyi yeniler.
  Future<void> setStockStatusFilter(StockStatus? status) async {
    if (_selectedStockStatus == status) {
      return;
    }
    _selectedStockStatus = status;
    await loadProducts();
  }

  /// Tüm arama ve filtreleri sıfırlayarak ürün listesini yeniler.
  Future<void> clearFilters() async {
    _searchQuery = '';
    _selectedCategoryId = null;
    _selectedStockStatus = null;
    await loadProducts();
  }

  /// Tekil aktif ürün detayını getirir.
  /// Hatalar liste ekranı hata şeridini kirletmeden çağıran ekrana iletilir.
  Future<ProductModel?> getProductById(int id) {
    return _repository.getProductById(id);
  }

  /// Yeni ürün ekler ve ardından listeyi otomatik yeniler.
  /// Hatalar form ekranı tarafından yerel olarak yakalanmak üzere yeniden fırlatılır.
  Future<int> addProduct(ProductModel product) async {
    final id = await _repository.insertProduct(product);
    await loadProducts(showLoading: false);
    return id;
  }

  /// Mevcut ürünü günceller ve ardından listeyi otomatik yeniler.
  /// Hatalar form ekranı tarafından yerel olarak yakalanmak üzere yeniden fırlatılır.
  Future<void> updateProduct(
    ProductModel product, {
    bool preserveStock = false,
  }) async {
    await _repository.updateProduct(product, preserveStock: preserveStock);
    await loadProducts(showLoading: false);
  }

  /// Ürünü siler (hareketi varsa soft-delete, yoksa hard-delete) ve listeyi yeniler.
  /// Hatalar detay ekranı tarafından yerel olarak yakalanmak üzere yeniden fırlatılır.
  Future<ProductDeleteResult> deleteProduct(int id) async {
    final result = await _repository.deleteProduct(id);
    await loadProducts(showLoading: false);
    return result;
  }

  void clearError() {
    if (_errorMessage == null) {
      return;
    }
    _errorMessage = null;
    _safeNotifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    _safeNotifyListeners();
  }

  void _safeNotifyListeners() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  String _extractErrorMessage(Object error) {
    if (error is AppException) {
      return error.message;
    }
    return 'Beklenmeyen bir hata oluştu: $error';
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
