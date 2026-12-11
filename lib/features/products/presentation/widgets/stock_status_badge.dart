import 'package:flutter/material.dart';

import '../../../../data/models/product_model.dart';

/// Ürünün stok durumunu (Normal / Kritik / Tükendi) renkli rozet olarak gösterir.
class StockStatusBadge extends StatelessWidget {
  const StockStatusBadge({super.key, required this.status});

  final StockStatus status;

  @override
  Widget build(BuildContext context) {
    final (Color bgColor, Color fgColor, IconData icon) = switch (status) {
      StockStatus.normal => (
        Colors.green.shade50,
        Colors.green.shade800,
        Icons.check_circle_outline,
      ),
      StockStatus.critical => (
        Colors.orange.shade50,
        Colors.orange.shade900,
        Icons.warning_amber_rounded,
      ),
      StockStatus.outOfStock => (
        Colors.red.shade50,
        Colors.red.shade800,
        Icons.cancel_outlined,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: fgColor.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 15, color: fgColor),
          const SizedBox(width: 4),
          Text(
            status.label,
            style: TextStyle(
              color: fgColor,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
