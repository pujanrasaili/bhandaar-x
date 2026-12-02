/// Payment methods the API accepts, with the labels shown to the user
const paymentMethods = {
  'CASH': 'Cash',
  'BANK_TRANSFER': 'Bank transfer',
  'ESEWA': 'eSewa',
  'KHALTI': 'Khalti',
  'OTHER': 'Other',
};

class Supplier {
  final String id;
  final String name;
  final String? phone;
  final String? address;
  final double balance; // what the shop still owes this supplier (calculated by the server)

  const Supplier({
    required this.id,
    required this.name,
    required this.phone,
    required this.address,
    required this.balance,
  });

  factory Supplier.fromJson(Map<String, dynamic> json) => Supplier(
        id: json['id'] as String,
        name: json['name'] as String,
        phone: json['phone'] as String?,
        address: json['address'] as String?,
        balance: (json['balance'] as num).toDouble(),
      );

  int get balancePaisa => (balance * 100).round();
}

class LedgerEntry {
  final String type; // 'PURCHASE' or 'PAYMENT'
  final String id;
  final DateTime date;
  final double amount;
  final double? paidNow; // purchases only
  final String? method; // payments only
  final String? note;

  const LedgerEntry({
    required this.type,
    required this.id,
    required this.date,
    required this.amount,
    required this.paidNow,
    required this.method,
    required this.note,
  });

  factory LedgerEntry.fromJson(Map<String, dynamic> json) => LedgerEntry(
        type: json['type'] as String,
        id: json['id'] as String,
        date: DateTime.parse(json['date'] as String).toLocal(),
        amount: (json['amount'] as num).toDouble(),
        paidNow: (json['paidNow'] as num?)?.toDouble(),
        method: json['method'] as String?,
        note: json['note'] as String?,
      );

  bool get isPurchase => type == 'PURCHASE';
}

class SupplierDetail {
  const SupplierDetail({required this.supplier, required this.ledger});
  final Supplier supplier;
  final List<LedgerEntry> ledger;
}
