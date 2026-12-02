class DailySummary {
  final String date;
  final double totalSales;
  final double estimatedProfit;
  final int saleCount;
  final int itemsSold;
  final int lowStockCount;

  const DailySummary({
    required this.date,
    required this.totalSales,
    required this.estimatedProfit,
    required this.saleCount,
    required this.itemsSold,
    required this.lowStockCount,
  });

  factory DailySummary.fromJson(Map<String, dynamic> json) => DailySummary(
        date: json['date'] as String,
        totalSales: (json['totalSales'] as num).toDouble(),
        estimatedProfit: (json['estimatedProfit'] as num).toDouble(),
        saleCount: json['saleCount'] as int,
        itemsSold: json['itemsSold'] as int,
        lowStockCount: json['lowStockCount'] as int,
      );
}
