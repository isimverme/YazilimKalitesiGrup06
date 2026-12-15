import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/app_formatters.dart';
import '../../../core/widgets/async_content.dart';
import '../../../data/models/user_model.dart';
import '../../auth_master_data/data/master_data_repository.dart';
import '../../auth_master_data/presentation/master_data_screen.dart';
import '../../auth_master_data/providers/auth_provider.dart';
import '../../products/presentation/screens/product_list_screen.dart';
import '../../stock_movements/presentation/critical_stock_screen.dart';
import '../../stock_movements/presentation/movement_history_screen.dart';
import '../data/dashboard_repository.dart';
import 'reports_screen.dart';
import 'settings_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.user});

  final UserModel user;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late var _summary = _load();
  static final _number = NumberFormat.decimalPattern('tr_TR');

  Future<DashboardSummary> _load() =>
      context.read<DashboardRepository>().load();

  void _refresh() => setState(() {
    _summary = _load();
  });

  Future<void> _open(Widget screen) async {
    await Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => screen));
    if (mounted) _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Stok Takip'),
        actions: [
          IconButton(
            tooltip: 'Yenile',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Çıkış yap',
            onPressed: context.read<AuthProvider>().signOut,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: AsyncContent(
        future: _summary,
        onRetry: _refresh,
        builder: (data) {
          final theme = Theme.of(context);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1040),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Envanter özeti',
                        style: theme.textTheme.headlineSmall,
                      ),
                      Text(
                        user.isAdmin
                            ? 'Yönetici · ${user.username}'
                            : 'Personel · ${user.username}',
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.tonalIcon(
                            onPressed: () =>
                                _open(ProductListScreen(isAdmin: user.isAdmin)),
                            icon: const Icon(Icons.inventory_2_outlined),
                            label: const Text('Ürünler'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _open(
                              CriticalStockScreen(isAdmin: user.isAdmin),
                            ),
                            icon: const Icon(
                              Icons.notification_important_outlined,
                            ),
                            label: const Text('Kritik stoklar'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _open(const ReportsScreen()),
                            icon: const Icon(Icons.description_outlined),
                            label: const Text('Raporlar'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _open(
                              MasterDataScreen(
                                kind: MasterDataKind.category,
                                user: user,
                              ),
                            ),
                            icon: const Icon(Icons.category_outlined),
                            label: const Text('Kategoriler'),
                          ),
                          if (user.isAdmin) ...[
                            OutlinedButton.icon(
                              onPressed: () => _open(
                                MasterDataScreen(
                                  kind: MasterDataKind.supplier,
                                  user: user,
                                ),
                              ),
                              icon: const Icon(Icons.local_shipping_outlined),
                              label: const Text('Tedarikçiler'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () =>
                                  _open(SettingsScreen(user: user)),
                              icon: const Icon(Icons.settings_outlined),
                              label: const Text('Ayarlar'),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 16),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final columns = constraints.maxWidth >= 760
                              ? 4
                              : (constraints.maxWidth >= 330 ? 2 : 1);
                          final width =
                              (constraints.maxWidth - 8 * (columns - 1)) /
                              columns;
                          final metrics = [
                            (
                              'Aktif ürün çeşidi',
                              _number.format(data.productCount),
                            ),
                            (
                              'Toplam stok adedi',
                              _number.format(data.quantity),
                            ),
                            (
                              'Envanter değeri',
                              AppFormatters.currency(data.cents / 100),
                            ),
                            (
                              'Kritik stoktaki ürün',
                              _number.format(data.criticalCount),
                            ),
                          ];
                          return Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final (label, value) in metrics)
                                SizedBox(
                                  width: width,
                                  child: Card(
                                    margin: EdgeInsets.zero,
                                    child: Padding(
                                      padding: const EdgeInsets.all(14),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            label,
                                            style: theme.textTheme.labelLarge,
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            value,
                                            style: theme.textTheme.titleLarge,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                      _CategoryChart(categories: data.categories),
                      _WeekChart(days: data.days),
                      const SizedBox(height: 12),
                      Text(
                        'Son 5 stok hareketi',
                        style: theme.textTheme.titleMedium,
                      ),
                      if (data.recent.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Text('Henüz stok hareketi yok.'),
                        )
                      else
                        for (final entry in data.recent)
                          MovementTile(entry: entry),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CategoryChart extends StatefulWidget {
  const _CategoryChart({required this.categories});

  final List<CategoryTotal> categories;

  @override
  State<_CategoryChart> createState() => _CategoryChartState();
}

class _CategoryChartState extends State<_CategoryChart> {
  bool _showValue = false;
  static const _colors = [
    Color(0xff176d61),
    Color(0xff3659a6),
    Color(0xffad6326),
    Color(0xff754794),
    Color(0xff9d3d59),
    Color(0xff487242),
  ];

  @override
  Widget build(BuildContext context) {
    final categories = widget.categories;
    final distribution = [
      for (final row in categories)
        if (row.quantity > 0) row,
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Kategori dağılımı',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (distribution.isEmpty)
              const Text('Grafik için stok kaydı bekleniyor.')
            else ...[
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('Stok adedi')),
                  ButtonSegment(value: true, label: Text('Envanter değeri')),
                ],
                selected: {_showValue},
                onSelectionChanged: (value) =>
                    setState(() => _showValue = value.single),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: SizedBox(
                  height: 155,
                  child: PieChart(
                    PieChartData(
                      sectionsSpace: 2,
                      centerSpaceRadius: 28,
                      sections: [
                        for (final (index, row) in distribution.indexed)
                          PieChartSectionData(
                            value: _showValue
                                ? row.cents / 100
                                : row.quantity.toDouble(),
                            color: _colors[index % _colors.length],
                            radius: 45,
                            showTitle: false,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              Wrap(
                spacing: 16,
                runSpacing: 6,
                children: [
                  for (final (index, row) in distribution.indexed)
                    _Legend(
                      color: _colors[index % _colors.length],
                      label:
                          '${row.name} · ${_showValue ? AppFormatters.currency(row.cents / 100) : row.quantity}',
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _WeekChart extends StatelessWidget {
  const _WeekChart({required this.days});

  final List<DailyTotal> days;
  static final _dateLabel = DateFormat('dd.MM');
  static const _inColor = Color(0xff176d61);
  static const _outColor = Color(0xffad6326);

  @override
  Widget build(BuildContext context) {
    final hasMovements = days.any((day) => day.added > 0 || day.removed > 0);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Son 7 günün giriş ve çıkışları',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (!hasMovements)
              const Text('Bu dönemde giriş veya çıkış kaydı yok.')
            else ...[
              const Wrap(
                spacing: 12,
                children: [
                  _Legend(color: _inColor, label: 'Giriş'),
                  _Legend(color: _outColor, label: 'Çıkış'),
                ],
              ),
              const SizedBox(height: 14),
              Semantics(
                label: days
                    .map(
                      (day) =>
                          '${_dateLabel.format(day.day)}, giriş ${day.added}, çıkış ${day.removed}',
                    )
                    .join('. '),
                child: SizedBox(
                  height: 190,
                  child: BarChart(
                    BarChartData(
                      alignment: BarChartAlignment.spaceAround,
                      minY: 0,
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(),
                        rightTitles: const AxisTitles(),
                        leftTitles: const AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 45,
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 26,
                            getTitlesWidget: (value, meta) {
                              final index = value.toInt();
                              if (index < 0 ||
                                  index >= days.length ||
                                  value != index) {
                                return const SizedBox.shrink();
                              }
                              return SideTitleWidget(
                                meta: meta,
                                child: Text(
                                  _dateLabel.format(days[index].day),
                                  style: const TextStyle(fontSize: 10),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      barGroups: [
                        for (final (index, day) in days.indexed)
                          BarChartGroupData(
                            x: index,
                            barRods: [
                              BarChartRodData(
                                toY: day.added.toDouble(),
                                color: _inColor,
                                width: 8,
                              ),
                              BarChartRodData(
                                toY: day.removed.toDouble(),
                                color: _outColor,
                                width: 8,
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(Icons.circle, color: color, size: 10),
      const SizedBox(width: 5),
      Flexible(child: Text(label)),
    ],
  );
}
