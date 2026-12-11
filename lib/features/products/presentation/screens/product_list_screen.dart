import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_keys.dart';
import '../../../../core/utils/app_formatters.dart';
import '../../../../data/models/category_model.dart';
import '../../../../data/models/product_model.dart';
import '../../providers/product_provider.dart';
import '../widgets/stock_status_badge.dart';
import 'product_detail_screen.dart';
import 'product_form_screen.dart';

/// Aktif ürünlerin listelendiği, anlık arama ve filtrelemenin yapıldığı ekran.
class ProductListScreen extends StatefulWidget {
  const ProductListScreen({super.key, this.isAdmin = true});

  /// Admin kullanıcılar ürün ekleyebilir, düzenleyebilir ve silebilir.
  /// `false` (Staff/Personel) durumunda salt okunur liste/detay modu aktiftir.
  final bool isAdmin;

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  late final TextEditingController _searchController;
  ProductProvider? _provider;

  @override
  void initState() {
    super.initState();
    final provider = context.read<ProductProvider>();
    _provider = provider;
    _searchController = TextEditingController(text: provider.searchQuery);
    provider.addListener(_syncSearchController);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ProductProvider>().initialize();
    });
  }

  void _syncSearchController() {
    final providerQuery = _provider?.searchQuery ?? '';
    if (_searchController.text != providerQuery) {
      _searchController.value = TextEditingValue(
        text: providerQuery,
        selection: TextSelection.collapsed(offset: providerQuery.length),
      );
    }
  }

  @override
  void dispose() {
    _provider?.removeListener(_syncSearchController);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openCreateProduct() async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const ProductFormScreen()),
    );
  }

  Future<void> _openProductDetail(ProductModel product) async {
    final productId = product.id;
    if (productId == null) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ProductDetailScreen(
          productId: productId,
          initialProduct: product,
          isAdmin: widget.isAdmin,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ürün Yönetimi'),
        actions: <Widget>[
          if (!widget.isAdmin)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Chip(
                avatar: const Icon(Icons.visibility_outlined, size: 16),
                label: const Text('Personel'),
                visualDensity: VisualDensity.compact,
              ),
            ),
          IconButton(
            tooltip: 'Yenile',
            icon: const Icon(Icons.refresh),
            onPressed: () => context.read<ProductProvider>().initialize(),
          ),
        ],
      ),
      body: Consumer<ProductProvider>(
        builder: (context, provider, _) {
          return Column(
            children: <Widget>[
              _buildSearchAndFilters(context, provider),
              if (provider.errorMessage != null)
                _buildErrorBanner(context, provider),
              Expanded(child: _buildBody(context, provider)),
            ],
          );
        },
      ),
      floatingActionButton: widget.isAdmin
          ? FloatingActionButton.extended(
              key: AppKeys.addProductFab,
              onPressed: _openCreateProduct,
              icon: const Icon(Icons.add),
              label: const Text('Yeni Ürün Ekle'),
            )
          : null,
    );
  }

  Widget _buildSearchAndFilters(
    BuildContext context,
    ProductProvider provider,
  ) {
    final categories = provider.categories;
    final hasSelectedCategory =
        provider.selectedCategoryId != null &&
        categories.any((c) => c.id == provider.selectedCategoryId);
    final effectiveCategoryId = hasSelectedCategory
        ? provider.selectedCategoryId
        : null;

    return Material(
      elevation: 1,
      color: Theme.of(context).colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            TextField(
              key: AppKeys.productSearchField,
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Ürün adı veya SKU ile ara...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: provider.searchQuery.isNotEmpty
                    ? IconButton(
                        tooltip: 'Aramayı temizle',
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          provider.setSearchQuery('');
                        },
                      )
                    : null,
                border: const OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: provider.setSearchQuery,
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: <Widget>[
                  SizedBox(
                    width: 210,
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Kategori',
                        border: OutlineInputBorder(),
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int?>(
                          key: AppKeys.productCategoryFilter,
                          value: effectiveCategoryId,
                          isExpanded: true,
                          isDense: true,
                          items: <DropdownMenuItem<int?>>[
                            const DropdownMenuItem<int?>(
                              value: null,
                              child: Text(
                                'Tüm Kategoriler',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            ...categories.map(
                              (CategoryModel category) =>
                                  DropdownMenuItem<int?>(
                                    value: category.id,
                                    child: Text(
                                      category.name,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                            ),
                          ],
                          onChanged: provider.setCategoryFilter,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  _buildStatusChip(
                    key: AppKeys.productStatusFilterAll,
                    label: 'Tümü',
                    selected: provider.selectedStockStatus == null,
                    onSelected: () => provider.setStockStatusFilter(null),
                  ),
                  const SizedBox(width: 8),
                  _buildStatusChip(
                    key: AppKeys.productStatusFilterNormal,
                    label: StockStatus.normal.label,
                    selected:
                        provider.selectedStockStatus == StockStatus.normal,
                    onSelected: () =>
                        provider.setStockStatusFilter(StockStatus.normal),
                    selectedColor: Colors.green.shade100,
                  ),
                  const SizedBox(width: 8),
                  _buildStatusChip(
                    key: AppKeys.productStatusFilterCritical,
                    label: StockStatus.critical.label,
                    selected:
                        provider.selectedStockStatus == StockStatus.critical,
                    onSelected: () =>
                        provider.setStockStatusFilter(StockStatus.critical),
                    selectedColor: Colors.orange.shade100,
                  ),
                  const SizedBox(width: 8),
                  _buildStatusChip(
                    key: AppKeys.productStatusFilterOut,
                    label: StockStatus.outOfStock.label,
                    selected:
                        provider.selectedStockStatus == StockStatus.outOfStock,
                    onSelected: () =>
                        provider.setStockStatusFilter(StockStatus.outOfStock),
                    selectedColor: Colors.red.shade100,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusChip({
    required Key key,
    required String label,
    required bool selected,
    required VoidCallback onSelected,
    Color? selectedColor,
  }) {
    return ChoiceChip(
      key: key,
      label: Text(label),
      selected: selected,
      selectedColor: selectedColor,
      onSelected: (_) => onSelected(),
    );
  }

  Widget _buildErrorBanner(BuildContext context, ProductProvider provider) {
    return Container(
      width: double.infinity,
      color: Colors.red.shade50,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: <Widget>[
          Icon(Icons.error_outline, color: Colors.red.shade800),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              provider.errorMessage!,
              style: TextStyle(color: Colors.red.shade900),
            ),
          ),
          TextButton(
            onPressed: () {
              provider.clearError();
              provider.initialize();
            },
            child: const Text('Tekrar Dene'),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context, ProductProvider provider) {
    if (provider.isLoading && provider.products.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.products.isEmpty) {
      return _buildEmptyState(context, provider);
    }

    return RefreshIndicator(
      onRefresh: provider.initialize,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
        itemCount: provider.products.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final product = provider.products[index];
          return _buildProductCard(context, product);
        },
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, ProductProvider provider) {
    final hasFilters = provider.hasActiveFilters;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              hasFilters ? Icons.search_off : Icons.inventory_2_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text(
              hasFilters
                  ? 'Arama veya filtre kriterlerine uygun ürün bulunamadı.'
                  : 'Henüz kayıtlı ürün bulunmuyor.',
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              hasFilters
                  ? 'Farklı bir arama terimi deneyebilir veya filtreleri temizleyebilirsiniz.'
                  : widget.isAdmin
                  ? 'Sağ alttaki "Yeni Ürün Ekle" butonunu kullanarak ilk ürünü ekleyebilirsiniz.'
                  : 'Sistem yöneticisi tarafından ürün eklendiğinde burada listelenecektir.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            if (hasFilters) ...<Widget>[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () {
                  _searchController.clear();
                  provider.clearFilters();
                },
                icon: const Icon(Icons.filter_alt_off),
                label: const Text('Filtreleri Temizle'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildProductCard(BuildContext context, ProductModel product) {
    final theme = Theme.of(context);
    return Card(
      key: product.id != null ? AppKeys.productCard(product.id!) : null,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openProductDetail(product),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          product.name,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'SKU: ${product.sku}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  StockStatusBadge(status: product.stockStatus),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 16,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  _InfoPill(
                    icon: Icons.category_outlined,
                    label: product.categoryName ?? 'Kategori Yok',
                  ),
                  _InfoPill(
                    icon: Icons.sell_outlined,
                    label: AppFormatters.currency(product.unitPrice),
                    bold: true,
                  ),
                  _InfoPill(
                    icon: Icons.inventory_outlined,
                    label: 'Stok: ${product.currentStock}',
                  ),
                  _InfoPill(
                    icon: Icons.notifications_active_outlined,
                    label: 'Kritik Eşik: ${product.minStockLevel}',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({required this.icon, required this.label, this.bold = false});

  final IconData icon;
  final String label;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: bold ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ],
    );
  }
}
