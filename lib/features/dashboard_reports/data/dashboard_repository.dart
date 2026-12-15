import '../../../data/models/stock_movement_model.dart';
import '../../products/data/product_repository.dart';
import '../../stock_movements/data/stock_repository.dart';

typedef CategoryTotal = ({String name, int quantity, int cents});
typedef DailyTotal = ({DateTime day, int added, int removed});

class DashboardSummary {
  const DashboardSummary({
    required this.productCount,
    required this.quantity,
    required this.cents,
    required this.criticalCount,
    required this.categories,
    required this.days,
    required this.recent,
  });

  final int productCount;
  final int quantity;
  final int cents;
  final int criticalCount;
  final List<CategoryTotal> categories;
  final List<DailyTotal> days;
  final List<MovementEntry> recent;
}

class DashboardRepository {
  DashboardRepository(this._products, this._stock);

  final ProductRepository _products;
  final StockRepository _stock;

  Future<DashboardSummary> load() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final start = DateTime(today.year, today.month, today.day - 6);
    final end = DateTime(today.year, today.month, today.day + 1);
    final (products, weekly, recent) = await (
      _products.getActiveProducts(),
      _stock.getMovements(start: start, endExclusive: end),
      _stock.getMovements(limit: 5),
    ).wait;

    var units = 0;
    var cents = 0;
    var critical = 0;
    final categories = <int, CategoryTotal>{};
    for (final product in products) {
      final value = product.currentStock * (product.unitPrice * 100).round();
      units += product.currentStock;
      cents += value;
      if (product.currentStock <= product.minStockLevel) critical++;
      final old = categories[product.categoryId];
      categories[product.categoryId] = (
        name: product.categoryName ?? 'Kategori',
        quantity: (old?.quantity ?? 0) + product.currentStock,
        cents: (old?.cents ?? 0) + value,
      );
    }

    final days = <DateTime, DailyTotal>{
      for (var index = 0; index < 7; index++)
        DateTime(start.year, start.month, start.day + index): (
          day: DateTime(start.year, start.month, start.day + index),
          added: 0,
          removed: 0,
        ),
    };
    for (final entry in weekly) {
      final movement = entry.movement;
      final date = movement.createdAt.toLocal();
      final key = DateTime(date.year, date.month, date.day);
      final total = days[key];
      if (total == null) continue;
      days[key] = (
        day: key,
        added:
            total.added +
            (movement.type == StockMovementModel.typeIn
                ? movement.quantity
                : 0),
        removed:
            total.removed +
            (movement.type == StockMovementModel.typeOut
                ? movement.quantity
                : 0),
      );
    }

    return DashboardSummary(
      productCount: products.length,
      quantity: units,
      cents: cents,
      criticalCount: critical,
      categories: categories.values.toList()
        ..sort((a, b) => b.quantity.compareTo(a.quantity)),
      days: days.values.toList(),
      recent: recent,
    );
  }
}
