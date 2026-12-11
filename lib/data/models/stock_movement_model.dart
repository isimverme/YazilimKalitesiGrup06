const Object _unset = Object();

/// `stock_movements` tablosunu temsil eden veri modeli.
class StockMovementModel {
  const StockMovementModel({
    this.id,
    required this.productId,
    required this.userId,
    required this.type,
    required this.quantity,
    required this.previousStock,
    required this.newStock,
    this.note,
    required this.createdAt,
  });

  static const String typeIn = 'IN';
  static const String typeOut = 'OUT';
  static const String typeAdjust = 'ADJUST';

  final int? id;
  final int productId;
  final int userId;
  final String type;
  final int quantity;
  final int previousStock;
  final int newStock;
  final String? note;
  final DateTime createdAt;

  factory StockMovementModel.fromMap(Map<String, dynamic> map) {
    return StockMovementModel(
      id: map['id'] as int?,
      productId: map['product_id'] as int,
      userId: map['user_id'] as int,
      type: map['type'] as String,
      quantity: map['quantity'] as int,
      previousStock: map['previous_stock'] as int,
      newStock: map['new_stock'] as int,
      note: map['note'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      if (id != null) 'id': id,
      'product_id': productId,
      'user_id': userId,
      'type': type,
      'quantity': quantity,
      'previous_stock': previousStock,
      'new_stock': newStock,
      'note': note,
      'created_at': createdAt.toIso8601String(),
    };
  }

  StockMovementModel copyWith({
    int? id,
    int? productId,
    int? userId,
    String? type,
    int? quantity,
    int? previousStock,
    int? newStock,
    Object? note = _unset,
    DateTime? createdAt,
  }) {
    return StockMovementModel(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      userId: userId ?? this.userId,
      type: type ?? this.type,
      quantity: quantity ?? this.quantity,
      previousStock: previousStock ?? this.previousStock,
      newStock: newStock ?? this.newStock,
      note: identical(note, _unset) ? this.note : note as String?,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is StockMovementModel &&
        other.id == id &&
        other.productId == productId &&
        other.userId == userId &&
        other.type == type &&
        other.quantity == quantity &&
        other.previousStock == previousStock &&
        other.newStock == newStock &&
        other.note == note &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode => Object.hash(
    id,
    productId,
    userId,
    type,
    quantity,
    previousStock,
    newStock,
    note,
    createdAt,
  );

  @override
  String toString() =>
      'StockMovementModel(id: $id, productId: $productId, type: $type, quantity: $quantity, $previousStock -> $newStock)';
}
