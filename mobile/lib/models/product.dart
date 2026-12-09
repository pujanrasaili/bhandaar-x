class Product {
  final String id;
  final String name;
  final String? sku;
  final String unit;
  final String? imageUrl;
  final String? preferredSupplierId;
  final double sellingPrice;
  final double? costPrice; // null for Staff: the server never sends it
  final int stockQty;
  final int lowStockAlert;
  final bool isLowStock;

  const Product({
    required this.id,
    required this.name,
    required this.sku,
    required this.unit,
    this.imageUrl,
    this.preferredSupplierId,
    required this.sellingPrice,
    required this.costPrice,
    required this.stockQty,
    required this.lowStockAlert,
    required this.isLowStock,
  });

  factory Product.fromJson(Map<String, dynamic> json) => Product(
    id: json['id'] as String,
    name: json['name'] as String,
    sku: json['sku'] as String?,
    unit: json['unit'] as String,
    imageUrl: json['imageUrl'] as String?,
    preferredSupplierId: json['preferredSupplierId'] as String?,
    sellingPrice: (json['sellingPrice'] as num).toDouble(),
    costPrice: (json['costPrice'] as num?)?.toDouble(),
    stockQty: json['stockQty'] as int,
    lowStockAlert: json['lowStockAlert'] as int,
    isLowStock: json['isLowStock'] as bool,
  );
}
