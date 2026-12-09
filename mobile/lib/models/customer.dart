class Customer {
  final String id;
  final String name;
  final String? phone;
  final String? address;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Customer({
    required this.id,
    required this.name,
    this.phone,
    this.address,
    this.createdAt,
    this.updatedAt,
  });

  factory Customer.fromJson(Map<String, dynamic> json) {
    return Customer(
      id: json['id'] as String,
      name: json['name'] as String,
      phone: json['phone'] as String?,
      address: json['address'] as String?,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? ''),
    );
  }
}

class CustomerSale {
  final String id;
  final String? customer;
  final double totalAmount;
  final double discountAmount;
  final int? discountRateBps;
  final String? paymentMethod;
  final DateTime createdAt;

  const CustomerSale({
    required this.id,
    this.customer,
    required this.totalAmount,
    required this.discountAmount,
    this.discountRateBps,
    this.paymentMethod,
    required this.createdAt,
  });

  double get subtotalAmount => totalAmount + discountAmount;

  factory CustomerSale.fromJson(Map<String, dynamic> json) {
    return CustomerSale(
      id: json['id'] as String,
      customer: json['customer'] as String?,
      totalAmount: (json['totalAmount'] as num).toDouble(),
      discountRateBps: (json['discountRateBps'] as num?)?.toInt(),
      paymentMethod: json['paymentMethod'] as String?,
      discountAmount: (json['discountAmount'] as num? ?? 0).toDouble(),
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}

class CustomerPage<T> {
  final List<T> items;
  final int page;
  final int limit;
  final int total;

  const CustomerPage({
    required this.items,
    required this.page,
    required this.limit,
    required this.total,
  });

  bool get hasMore => page * limit < total;

  factory CustomerPage.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) decode,
  ) {
    return CustomerPage(
      items: (json['items'] as List)
          .map((item) => decode(item as Map<String, dynamic>))
          .toList(),
      page: (json['page'] as num).toInt(),
      limit: (json['limit'] as num).toInt(),
      total: (json['total'] as num).toInt(),
    );
  }
}
