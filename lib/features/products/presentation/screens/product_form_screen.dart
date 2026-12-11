import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_keys.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/validators/app_validators.dart';
import '../../../../data/models/category_model.dart';
import '../../../../data/models/product_model.dart';
import '../../../../data/models/supplier_model.dart';
import '../../providers/product_provider.dart';

/// Yeni ürün ekleme ve mevcut ürünü düzenleme form ekranı.
class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({super.key, this.product});

  /// `null` ise yeni ürün ekleme, dolu ise ürün düzenleme modunda açılır.
  final ProductModel? product;

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _skuController;
  late final TextEditingController _priceController;
  late final TextEditingController _stockController;
  late final TextEditingController _minStockController;

  int? _selectedCategoryId;
  int? _selectedSupplierId;

  bool _isSubmitting = false;
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;
  String? _skuConflictError;
  String? _formError;

  bool get _isEditMode => widget.product != null;

  @override
  void initState() {
    super.initState();
    final product = widget.product;
    _nameController = TextEditingController(text: product?.name ?? '');
    _skuController = TextEditingController(text: product?.sku ?? '');
    _priceController = TextEditingController(
      text: product != null ? product.unitPrice.toStringAsFixed(2) : '',
    );
    _stockController = TextEditingController(
      text: product != null ? product.currentStock.toString() : '0',
    );
    _minStockController = TextEditingController(
      text: product != null ? product.minStockLevel.toString() : '0',
    );
    _selectedCategoryId = product?.categoryId;
    _selectedSupplierId = product?.supplierId;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ProductProvider>().loadReferenceData();
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _skuController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _minStockController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _skuConflictError = null;
      _formError = null;
    });

    if (!_formKey.currentState!.validate()) {
      setState(() {
        _autovalidateMode = AutovalidateMode.onUserInteraction;
      });
      return;
    }

    if (_selectedCategoryId == null || _selectedSupplierId == null) {
      setState(() {
        _formError =
            'Lütfen devam etmeden önce kategori ve tedarikçi seçiniz.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    final provider = context.read<ProductProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final normalizedSku = AppValidators.normalizeSku(_skuController.text);
    final unitPrice = double.parse(_priceController.text.trim());
    final currentStock = _isEditMode
        ? widget.product!.currentStock
        : int.parse(_stockController.text.trim());
    final minStockLevel = int.parse(_minStockController.text.trim());

    try {
      if (_isEditMode) {
        final updated = widget.product!.copyWith(
          name: _nameController.text.trim(),
          sku: normalizedSku,
          categoryId: _selectedCategoryId,
          supplierId: _selectedSupplierId,
          unitPrice: unitPrice,
          currentStock: currentStock,
          minStockLevel: minStockLevel,
        );
        await provider.updateProduct(updated, preserveStock: true);
        if (!mounted) return;
        messenger.showSnackBar(
          const SnackBar(content: Text('Ürün başarıyla güncellendi.')),
        );
        navigator.pop(true);
      } else {
        final newProduct = ProductModel(
          name: _nameController.text.trim(),
          sku: normalizedSku,
          categoryId: _selectedCategoryId!,
          supplierId: _selectedSupplierId!,
          unitPrice: unitPrice,
          currentStock: currentStock,
          minStockLevel: minStockLevel,
          createdAt: DateTime.now(),
        );
        await provider.addProduct(newProduct);
        if (!mounted) return;
        messenger.showSnackBar(
          const SnackBar(content: Text('Ürün başarıyla eklendi.')),
        );
        navigator.pop(true);
      }
    } on DuplicateSkuException catch (e) {
      if (!mounted) return;
      setState(() {
        _skuConflictError = e.message;
        _formError = e.message;
      });
      messenger.showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() {
        _formError = e.message;
      });
      messenger.showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      final message = 'İşlem sırasında beklenmeyen bir hata oluştu: $e';
      setState(() {
        _formError = message;
      });
      messenger.showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red.shade700),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? 'Ürünü Düzenle' : 'Yeni Ürün Ekle'),
      ),
      body: Consumer<ProductProvider>(
        builder: (context, provider, _) {
          final categories = provider.categories;
          final suppliers = provider.suppliers;
          final missingReferenceData = categories.isEmpty || suppliers.isEmpty;

          final validCategoryValue =
              categories.any((c) => c.id == _selectedCategoryId)
              ? _selectedCategoryId
              : null;
          final validSupplierValue =
              suppliers.any((s) => s.id == _selectedSupplierId)
              ? _selectedSupplierId
              : null;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Form(
                  key: _formKey,
                  autovalidateMode: _autovalidateMode,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      if (missingReferenceData)
                        _buildMissingReferenceWarning(
                          categoriesEmpty: categories.isEmpty,
                          suppliersEmpty: suppliers.isEmpty,
                        ),
                      TextFormField(
                        key: AppKeys.productNameField,
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Ürün Adı *',
                          hintText: 'Örn. Kablosuz Optik Mouse',
                          border: OutlineInputBorder(),
                        ),
                        textInputAction: TextInputAction.next,
                        validator: AppValidators.validateProductName,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        key: AppKeys.productSkuField,
                        controller: _skuController,
                        decoration: InputDecoration(
                          labelText: 'SKU Kodu *',
                          hintText: 'Örn. ELK-001',
                          helperText:
                              '3-20 karakter, yalnızca harf, rakam ve tire (-). Kayıt sırasında büyük harfe çevrilir.',
                          errorText: _skuConflictError,
                          border: const OutlineInputBorder(),
                        ),
                        textCapitalization: TextCapitalization.characters,
                        textInputAction: TextInputAction.next,
                        onChanged: (_) {
                          if (_skuConflictError != null || _formError != null) {
                            setState(() {
                              _skuConflictError = null;
                              _formError = null;
                            });
                          }
                        },
                        validator: AppValidators.validateSku,
                      ),
                      const SizedBox(height: 16),
                      FormField<int>(
                        validator: (_) {
                          if (categories.isEmpty) {
                            return 'Önce en az bir kategori tanımlanmalıdır.';
                          }
                          if (validCategoryValue == null) {
                            return 'Lütfen bir kategori seçiniz.';
                          }
                          return null;
                        },
                        builder: (FormFieldState<int> field) {
                          return InputDecorator(
                            decoration: InputDecoration(
                              labelText: 'Kategori *',
                              border: const OutlineInputBorder(),
                              errorText: field.errorText,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<int>(
                                key: AppKeys.productCategoryDropdown,
                                value: validCategoryValue,
                                isExpanded: true,
                                hint: Text(
                                  categories.isEmpty
                                      ? 'Kayıtlı kategori bulunmuyor'
                                      : 'Kategori seçiniz',
                                ),
                                items: categories
                                    .where((c) => c.id != null)
                                    .map(
                                      (CategoryModel category) =>
                                          DropdownMenuItem<int>(
                                            value: category.id,
                                            child: Text(category.name),
                                          ),
                                    )
                                    .toList(),
                                onChanged: categories.isEmpty
                                    ? null
                                    : (int? value) {
                                        setState(() {
                                          _selectedCategoryId = value;
                                        });
                                        field.didChange(value);
                                      },
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                      FormField<int>(
                        validator: (_) {
                          if (suppliers.isEmpty) {
                            return 'Önce en az bir tedarikçi tanımlanmalıdır.';
                          }
                          if (validSupplierValue == null) {
                            return 'Lütfen bir tedarikçi seçiniz.';
                          }
                          return null;
                        },
                        builder: (FormFieldState<int> field) {
                          return InputDecorator(
                            decoration: InputDecoration(
                              labelText: 'Tedarikçi *',
                              border: const OutlineInputBorder(),
                              errorText: field.errorText,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<int>(
                                key: AppKeys.productSupplierDropdown,
                                value: validSupplierValue,
                                isExpanded: true,
                                hint: Text(
                                  suppliers.isEmpty
                                      ? 'Kayıtlı tedarikçi bulunmuyor'
                                      : 'Tedarikçi seçiniz',
                                ),
                                items: suppliers
                                    .where((s) => s.id != null)
                                    .map(
                                      (SupplierModel supplier) =>
                                          DropdownMenuItem<int>(
                                            value: supplier.id,
                                            child: Text(supplier.name),
                                          ),
                                    )
                                    .toList(),
                                onChanged: suppliers.isEmpty
                                    ? null
                                    : (int? value) {
                                        setState(() {
                                          _selectedSupplierId = value;
                                        });
                                        field.didChange(value);
                                      },
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        key: AppKeys.productPriceField,
                        controller: _priceController,
                        decoration: const InputDecoration(
                          labelText: 'Birim Fiyat (₺) *',
                          hintText: 'Örn. 149.90',
                          helperText:
                              '0.01 - 999999.99 aralığında, ondalık ayırıcı olarak nokta (.) kullanınız.',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        textInputAction: TextInputAction.next,
                        validator: AppValidators.validateUnitPrice,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        key: AppKeys.productStockField,
                        controller: _stockController,
                        readOnly: _isEditMode,
                        decoration: InputDecoration(
                          labelText: 'Mevcut Stok *',
                          hintText: '0 - 100000',
                          helperText: _isEditMode
                              ? 'Düzenleme modunda mevcut stok salt okunurdur; stok hareketleri ekranından güncellenir.'
                              : '0 ile 100000 arasında tam sayı giriniz.',
                          suffixIcon: _isEditMode
                              ? const Icon(Icons.lock_outline)
                              : null,
                          border: const OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        validator: _isEditMode
                            ? null
                            : AppValidators.validateStock,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        key: AppKeys.productMinStockField,
                        controller: _minStockController,
                        decoration: const InputDecoration(
                          labelText: 'Kritik Stok Eşiği *',
                          hintText: '0 - 100000',
                          helperText:
                              'Mevcut stok bu değerin altına veya eşiğe indiğinde ürün "Kritik" olarak işaretlenir.',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                        validator: AppValidators.validateMinStockLevel,
                      ),
                      if (_formError != null) ...<Widget>[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.red.shade300),
                          ),
                          child: Row(
                            children: <Widget>[
                              Icon(
                                Icons.error_outline,
                                color: Colors.red.shade800,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _formError!,
                                  style: TextStyle(color: Colors.red.shade900),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        key: AppKeys.saveProductButton,
                        onPressed: (_isSubmitting || missingReferenceData)
                            ? null
                            : _submit,
                        icon: _isSubmitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.save_outlined),
                        label: Text(
                          _isEditMode ? 'Değişiklikleri Kaydet' : 'Ürünü Kaydet',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMissingReferenceWarning({
    required bool categoriesEmpty,
    required bool suppliersEmpty,
  }) {
    final String missingPart;
    if (categoriesEmpty && suppliersEmpty) {
      missingPart = 'kategori ve tedarikçi';
    } else if (categoriesEmpty) {
      missingPart = 'kategori';
    } else {
      missingPart = 'tedarikçi';
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Card(
        color: Colors.amber.shade50,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: Colors.amber.shade400),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(Icons.warning_amber_rounded, color: Colors.amber.shade900),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Veritabanında henüz kayıtlı $missingPart bulunmuyor. '
                  'Ürün kaydedebilmek için önce en az bir kategori ve bir tedarikçi eklenmelidir.',
                  style: TextStyle(color: Colors.amber.shade900),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
