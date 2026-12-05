class StockMovement {
  final String type; // IN, OUT or ADJUSTMENT
  final int quantity;
  final int before;
  final int after;
  final String? note;
  final String? by;
  final DateTime createdAt;

  const StockMovement({
    required this.type,
    required this.quantity,
    required this.before,
    required this.after,
    required this.note,
    required this.by,
    required this.createdAt,
  });

  factory StockMovement.fromJson(Map<String, dynamic> json) => StockMovement(
        type: json['type'] as String,
        quantity: json['quantity'] as int,
        before: json['quantityBefore'] as int,
        after: json['quantityAfter'] as int,
        note: json['note'] as String?,
        by: json['by'] as String?,
        createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
      );
}
