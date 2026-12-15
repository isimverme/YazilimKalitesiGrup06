import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/async_content.dart';
import '../../../data/models/product_model.dart';
import '../../products/data/product_repository.dart';
import '../../products/presentation/screens/product_detail_screen.dart';
import '../../products/presentation/widgets/stock_status_badge.dart';

class CriticalStockScreen extends StatefulWidget {
  const CriticalStockScreen({super.key, required this.isAdmin});

  final bool isAdmin;

  @override
  State<CriticalStockScreen> createState() => _CriticalStockScreenState();
}

class _CriticalStockScreenState extends State<CriticalStockScreen> {
  late var _products = _load();

  Future<List<ProductModel>> _load() =>
      context.read<ProductRepository>().getCriticalProducts();

  void _refresh() => setState(() {
    _products = _load();
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kritik stoklar')),
      body: AsyncContent(
        future: _products,
        onRetry: _refresh,
        builder: (products) => products.isEmpty
            ? const Center(child: Text('Kritik eşiğe ulaşan ürün yok.'))
            : ListView.builder(
                itemCount: products.length,
                itemBuilder: (_, index) {
                  final product = products[index];
                  return ListTile(
                    title: Text(product.name),
                    subtitle: Text(
                      '${product.sku} · ${product.currentStock} adet · Eşik ${product.minStockLevel}',
                    ),
                    trailing: StockStatusBadge(status: product.stockStatus),
                    onTap: () async {
                      await Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (_) => ProductDetailScreen(
                            productId: product.id!,
                            initialProduct: product,
                            isAdmin: widget.isAdmin,
                          ),
                        ),
                      );
                      if (mounted) _refresh();
                    },
                  );
                },
              ),
      ),
    );
  }
}
