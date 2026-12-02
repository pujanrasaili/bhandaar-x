class Supplier {
  final String id;
  final String name;
  final String? phone;
  final String? address;
  final double balance;
  final DateTime createdAt;

  const Supplier({
    required this.id,
    required this.name,
    required this.phone,
    required this.address,
    required this.balance,
    required this.createdAt,
  });

  factory Supplier.fromJson(Map<String, dynamic> json) => Supplier(
        id: json['id'] as String,
        name: json['name'] as String,
        phone: json['phone'] as String?,
        address: json['address'] as String?,
        balance: (json['balance'] as num).toDouble(),
        createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
      );
}

class LedgerEntry {
  final String type; // 'PURCHASE' or 'PAYMENT'
  final String id;
  final DateTime date;
  final double amount;
  final double? paidNow;
  final String? method;
  final String? note;

  const LedgerEntry({
    required this.type,
    required this.id,
    required this.date,
    required this.amount,
    this.paidNow,
    this.method,
    this.note,
  });

  bool get isPurchase => type == 'PURCHASE';

  factory LedgerEntry.fromJson(Map<String, dynamic> json) => LedgerEntry(
        type: json['type'] as String,
        id: json['id'] as String,
        date: DateTime.parse(json['date'] as String).toLocal(),
        amount: (json['amount'] as num).toDouble(),
        paidNow: (json['paidNow'] as num?)?.toDouble(),
        method: json['method'] as String?,
        note: json['note'] as String?,
      );
}

class SupplierDetail {
  final Supplier supplier;
  final List<LedgerEntry> ledger;

  const SupplierDetail({required this.supplier, required this.ledger});
}
