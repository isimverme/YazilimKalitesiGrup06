import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_keys.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/utils/app_formatters.dart';
import '../../../../data/models/product_model.dart';
import '../../../auth_master_data/providers/auth_provider.dart';
import '../../../stock_movements/presentation/movement_form_screen.dart';
import '../../../stock_movements/presentation/movement_history_screen.dart';
import '../../data/product_repository.dart';
import '../../providers/product_provider.dart';
import '../widgets/stock_status_badge.dart';
import 'product_form_screen.dart';

/// Tekil ürün detaylarını, envanter değerini ve admin aksiyonlarını gösteren ekran.
class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({
    super.key,
    required this.productId,
    this.initialProduct,
    this.isAdmin = true,
  });

  final int productId;
  final ProductModel? initialProduct;
  final bool isAdmin;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  ProductModel? _product;
  bool _isLoading = true;
  bool _isDeleting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _product = widget.initialProduct;
    _isLoading = widget.initialProduct == null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadProduct();
    });
  }

  Future<void> _loadProduct() async {
    setState(() {
      _isLoading = _product == null;
      _errorMessage = null;
    });

    try {
      final fetched = await context.read<ProductProvider>().getProductById(
        widget.productId,
      );
      if (!mounted) return;
      setState(() {
        _product = fetched;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e is AppException
            ? e.message
            : 'Ürün detayları yüklenirken hata oluştu: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _openEdit(ProductModel product) async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ProductFormScreen(product: product),
      ),
    );
    if (updated == true && mounted) {
      await _loadProduct();
    }
  }

  Future<void> _openStockMovement(ProductModel product) async {
    final user = context.read<AuthProvider>().user!;
    final provider = context.read<ProductProvider>();
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => MovementFormScreen(product: product, user: user),
      ),
    );
    if (saved != true || !mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Stok hareketi kaydedildi.')));
    await Future.wait([
      _loadProduct(),
      provider.loadProducts(showLoading: false),
    ]);
  }

  Future<void> _confirmAndDelete(ProductModel product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Ürünü Sil'),
          content: Text(
            '"${product.name}" (${product.sku}) ürününü silmek istediğinize emin misiniz?\n\n'
            'Not: Ürüne ait stok hareketi varsa kayıt geçmişini korumak için ürün kalıcı olarak silinmez, pasife alınır.',
          ),
          actions: <Widget>[
            TextButton(
              key: AppKeys.cancelDeleteButton,
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Vazgeç'),
            ),
            FilledButton(
              key: AppKeys.confirmDeleteButton,
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red.shade700,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Sil'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    setState(() {
      _isDeleting = true;
    });

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    try {
      final result = await context.read<ProductProvider>().deleteProduct(
        product.id!,
      );
      if (!mounted) return;

      final message = result == ProductDeleteResult.softDeleted
          ? 'Ürüne ait stok hareketi bulunduğu için kayıt kalıcı olarak silinmedi, mantıksal olarak pasife alındı.'
          : 'Ürün başarıyla silindi.';

      messenger.showSnackBar(SnackBar(content: Text(message)));
      navigator.pop(true);
    } on AppException catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text('Silme işlemi sırasında hata oluştu: $e'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isDeleting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final product = _product;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ürün Detayı'),
        actions: <Widget>[
          if (widget.isAdmin && product != null) ...<Widget>[
            IconButton(
              key: AppKeys.editProductButton,
              tooltip: 'Düzenle',
              icon: const Icon(Icons.edit_outlined),
              onPressed: _isDeleting ? null : () => _openEdit(product),
            ),
            IconButton(
              key: AppKeys.deleteProductButton,
              tooltip: 'Sil',
              icon: const Icon(Icons.delete_outline),
              onPressed: _isDeleting ? null : () => _confirmAndDelete(product),
            ),
          ],
        ],
      ),
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(Icons.error_outline, size: 48, color: Colors.red.shade700),
              const SizedBox(height: 12),
              Text(_errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: _loadProduct,
                child: const Text('Tekrar Dene'),
              ),
            ],
          ),
        ),
      );
    }

    final product = _product;
    if (product == null) {
      return const Center(child: Text('Ürün bulunamadı veya pasife alınmış.'));
    }

    final theme = Theme.of(context);
    final hasSession = context.read<AuthProvider?>()?.user != null;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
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
                                  style: theme.textTheme.headlineSmall
                                      ?.copyWith(fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'SKU: ${product.sku}',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          StockStatusBadge(status: product.stockStatus),
                        ],
                      ),
                      const Divider(height: 28),
                      _DetailRow(
                        icon: Icons.category_outlined,
                        label: 'Kategori',
                        value: product.categoryName ?? 'Belirtilmemiş',
                      ),
                      _DetailRow(
                        icon: Icons.local_shipping_outlined,
                        label: 'Tedarikçi',
                        value: product.supplierName ?? 'Belirtilmemiş',
                      ),
                      _DetailRow(
                        icon: Icons.sell_outlined,
                        label: 'Birim Fiyat',
                        value: AppFormatters.currency(product.unitPrice),
                      ),
                      _DetailRow(
                        icon: Icons.inventory_2_outlined,
                        label: 'Mevcut Stok',
                        value: '${product.currentStock} adet',
                      ),
                      _DetailRow(
                        icon: Icons.notifications_active_outlined,
                        label: 'Kritik Stok Eşiği',
                        value: '${product.minStockLevel} adet',
                      ),
                      _DetailRow(
                        icon: Icons.account_balance_wallet_outlined,
                        label: 'Toplam Envanter Değeri',
                        value: AppFormatters.currency(
                          product.totalInventoryValue,
                        ),
                        highlight: true,
                      ),
                      _DetailRow(
                        icon: Icons.calendar_today_outlined,
                        label: 'Oluşturulma Tarihi',
                        value: AppFormatters.dateTime(product.createdAt),
                      ),
                    ],
                  ),
                ),
              ),
              if (hasSession)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: _isDeleting
                            ? null
                            : () => _openStockMovement(product),
                        icon: const Icon(Icons.swap_horiz),
                        label: const Text('Stok işlemi'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).push<void>(
                          MaterialPageRoute(
                            builder: (_) => MovementHistoryScreen(
                              productId: widget.productId,
                              productName: product.name,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.history),
                        label: const Text('Hareket geçmişi'),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 20, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: highlight ? FontWeight.bold : FontWeight.w500,
                color: highlight ? theme.colorScheme.primary : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
