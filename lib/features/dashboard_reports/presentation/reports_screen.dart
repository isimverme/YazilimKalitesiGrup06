import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_keys.dart';
import '../../../core/utils/app_formatters.dart';
import '../../../core/widgets/async_content.dart';
import '../../../data/models/category_model.dart';
import '../../products/data/product_repository.dart';
import '../../stock_movements/presentation/movement_history_screen.dart';
import '../data/report_repository.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  static final _dateFormat = DateFormat('dd.MM.yyyy');
  DateTime? _start;
  DateTime? _end;
  int? _category;
  String? _type;
  bool _showMovements = true;
  bool _exporting = false;
  int _filterRevision = 0;
  late var _categories = _loadCategories();
  late var _report = _load();

  Future<List<CategoryModel>> _loadCategories() =>
      context.read<ProductRepository>().getReportCategories();

  Future<InventoryReport> _load() => context.read<ReportRepository>().load(
    categoryId: _category,
    type: _type,
    start: _start,
    end: _end,
  );

  Future<void> _pickDate({required bool isStart}) async {
    final date = await showDatePicker(
      context: context,
      initialDate: isStart ? _start ?? _end : _end ?? _start,
      firstDate: isStart ? DateTime(2000) : _start ?? DateTime(2000),
      lastDate: isStart ? _end ?? DateTime(2100) : DateTime(2100),
    );
    if (date == null || !mounted) return;
    setState(() {
      if (isStart) {
        _start = date;
      } else {
        _end = date;
      }
      _report = _load();
    });
  }

  void _clear() => setState(() {
    _start = _end = null;
    _category = null;
    _type = null;
    _filterRevision++;
    _report = _load();
  });

  Future<void> _export(InventoryReport report) async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final path = await context.read<ReportRepository>().export(
        report,
        movements: _showMovements,
      );
      if (!mounted || path == null) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('CSV kaydedildi. $path'),
          action: Platform.isAndroid
              ? null
              : SnackBarAction(
                  label: 'Konumu kopyala',
                  onPressed: () => Clipboard.setData(ClipboardData(text: path)),
                ),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('CSV kaydedilemedi. Tekrar deneyin.')),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Raporlar')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('Hareketler')),
                ButtonSegment(value: false, label: Text('Güncel stok')),
              ],
              selected: {_showMovements},
              onSelectionChanged: (value) =>
                  setState(() => _showMovements = value.single),
            ),
          ),
          const SizedBox(height: 16),
          AsyncContent(
            future: _categories,
            onRetry: () => setState(() {
              _categories = _loadCategories();
            }),
            builder: (categories) => Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  key: ValueKey('type-$_filterRevision'),
                  width: 190,
                  child: DropdownButtonFormField<String>(
                    key: AppKeys.reportType,
                    decoration: const InputDecoration(labelText: 'İşlem türü'),
                    initialValue: _type,
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text('Tüm işlemler'),
                      ),
                      for (final entry in movementLabels.entries)
                        DropdownMenuItem(
                          value: entry.key,
                          child: Text(entry.value),
                        ),
                    ],
                    onChanged: (value) => setState(() {
                      _type = value;
                      _report = _load();
                    }),
                  ),
                ),
                SizedBox(
                  key: ValueKey('category-$_filterRevision'),
                  width: 215,
                  child: DropdownButtonFormField<int>(
                    key: AppKeys.reportCategory,
                    decoration: const InputDecoration(labelText: 'Kategori'),
                    isExpanded: true,
                    initialValue: _category,
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text('Tüm kategoriler'),
                      ),
                      for (final category in categories)
                        DropdownMenuItem(
                          value: category.id,
                          child: Text(
                            category.name,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (value) => setState(() {
                      _category = value;
                      _report = _load();
                    }),
                  ),
                ),
                OutlinedButton.icon(
                  key: AppKeys.reportStartDate,
                  onPressed: () => _pickDate(isStart: true),
                  icon: const Icon(Icons.event_outlined),
                  label: Text(
                    _start == null
                        ? 'Başlangıç tarihi'
                        : _dateFormat.format(_start!),
                  ),
                ),
                OutlinedButton.icon(
                  key: AppKeys.reportEndDate,
                  onPressed: () => _pickDate(isStart: false),
                  icon: const Icon(Icons.event_outlined),
                  label: Text(
                    _end == null ? 'Bitiş tarihi' : _dateFormat.format(_end!),
                  ),
                ),
                TextButton(
                  onPressed: _clear,
                  child: const Text('Filtreleri temizle'),
                ),
              ],
            ),
          ),
          if (!_showMovements &&
              (_start != null || _end != null || _type != null))
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text(
                'Filtreye uyan hareketi bulunan ürünlerin güncel stoku gösteriliyor.',
              ),
            ),
          const Divider(height: 28),
          AsyncContent(
            future: _report,
            onRetry: () => setState(() {
              _report = _load();
            }),
            builder: (report) {
              final count = _showMovements
                  ? report.movements.length
                  : report.products.length;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      FilledButton.icon(
                        onPressed: _exporting || count == 0
                            ? null
                            : () => _export(report),
                        icon: const Icon(Icons.download_outlined),
                        label: Text(
                          _exporting ? 'Kaydediliyor…' : 'CSV dışa aktar',
                        ),
                      ),
                      Text('$count kayıt'),
                    ],
                  ),
                  if (count == 0)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Center(
                        child: Text('Bu filtrelerle eşleşen kayıt yok.'),
                      ),
                    )
                  else if (_showMovements)
                    for (final entry in report.movements)
                      MovementTile(entry: entry)
                  else
                    for (final product in report.products)
                      ListTile(
                        title: Text(product.name),
                        subtitle: Text(
                          '${product.sku} · ${product.categoryName} · ${product.stockStatus.label}',
                        ),
                        trailing: Text(
                          '${product.currentStock} adet · ${AppFormatters.currency(product.totalInventoryValue)}',
                        ),
                      ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
