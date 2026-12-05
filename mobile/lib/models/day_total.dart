class DayTotal {
  final DateTime date; // the Nepal calendar date, as sent by the server
  final double total;
  final int saleCount;

  const DayTotal({
    required this.date,
    required this.total,
    required this.saleCount,
  });

  factory DayTotal.fromJson(Map<String, dynamic> json) => DayTotal(
    date: DateTime.parse(json['date'] as String),
    total: (json['total'] as num).toDouble(),
    saleCount: json['saleCount'] as int,
  );

  /// Whole paisa, so comparisons and sums have no floating-point drift
  int get paisa => (total * 100).round();
}
