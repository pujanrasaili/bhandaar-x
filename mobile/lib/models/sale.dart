class SaleLine {
  final String name;
  final String unit;
  final int quantity;
  final double unitPrice;
  final double lineTotal;

  const SaleLine({
    required this.name,
    required this.unit,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
  });

  factory SaleLine.fromJson(Map<String, dynamic> json) => SaleLine(
        name: json['name'] as String,
        unit: json['unit'] as String,
        quantity: json['quantity'] as int,
        unitPrice: (json['unitPrice'] as num).toDouble(),
        lineTotal: (json['lineTotal'] as num).toDouble(),
      );
}

class Sale {
  final String id;
  final String? customer;
  final double totalAmount;
  final String? soldBy;
  final DateTime createdAt;
  final List<SaleLine> items;

  const Sale({
    required this.id,
    required this.customer,
    required this.totalAmount,
    required this.soldBy,
    required this.createdAt,
    required this.items,
  });

  factory Sale.fromJson(Map<String, dynamic> json) => Sale(
        id: json['id'] as String,
        customer: json['customer'] as String?,
        totalAmount: (json['totalAmount'] as num).toDouble(),
        soldBy: json['soldBy'] as String?,
        createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
        items: (json['items'] as List)
            .map((e) => SaleLine.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
