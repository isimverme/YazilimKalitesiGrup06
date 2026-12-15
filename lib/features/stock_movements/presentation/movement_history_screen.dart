import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/app_formatters.dart';
import '../../../core/widgets/async_content.dart';
import '../../../data/models/stock_movement_model.dart';
import '../data/stock_repository.dart';

const movementLabels = {
  StockMovementModel.typeIn: 'Stok girişi',
  StockMovementModel.typeOut: 'Stok çıkışı',
  StockMovementModel.typeAdjust: 'Sayım düzeltmesi',
};

class MovementTile extends StatelessWidget {
  const MovementTile({super.key, required this.entry});

  final MovementEntry entry;

  @override
  Widget build(BuildContext context) {
    final movement = entry.movement;
    final icon = switch (movement.type) {
      StockMovementModel.typeIn => Icons.south_west,
      StockMovementModel.typeOut => Icons.north_east,
      _ => Icons.rule,
    };
    return ListTile(
      leading: Icon(icon),
      title: Text('${entry.productName} · ${movementLabels[movement.type]}'),
      subtitle: Text(
        [
          '${AppFormatters.dateTime(movement.createdAt.toLocal())} · ${entry.username}',
          '${movement.previousStock} → ${movement.newStock} adet',
          if (movement.note case final String note) note,
        ].join('\n'),
      ),
    );
  }
}

class MovementHistoryScreen extends StatefulWidget {
  const MovementHistoryScreen({
    super.key,
    required this.productId,
    required this.productName,
  });

  final int productId;
  final String productName;

  @override
  State<MovementHistoryScreen> createState() => _MovementHistoryScreenState();
}

class _MovementHistoryScreenState extends State<MovementHistoryScreen> {
  late var _movements = _load();

  Future<List<MovementEntry>> _load() =>
      context.read<StockRepository>().getMovements(productId: widget.productId);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Hareket geçmişi')),
      body: AsyncContent(
        future: _movements,
        onRetry: () => setState(() {
          _movements = _load();
        }),
        builder: (entries) => entries.isEmpty
            ? Center(
                child: Text('${widget.productName} için kayıtlı hareket yok.'),
              )
            : ListView.builder(
                itemCount: entries.length,
                itemBuilder: (_, index) => MovementTile(entry: entries[index]),
              ),
      ),
    );
  }
}
