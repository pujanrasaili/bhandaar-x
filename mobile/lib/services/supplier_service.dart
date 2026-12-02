import '../models/supplier.dart';
import 'api_client.dart';

class PaymentResult {
  const PaymentResult({required this.id, required this.amount, required this.duplicate});
  final String id;
  final double amount;
  final bool duplicate;
}

class SupplierService {
  final _api = ApiClient.instance;

  Future<List<Supplier>> list({String? search}) async {
    final q = search?.trim() ?? '';
    final res = await _api.get('/suppliers', query: {
      if (q.isNotEmpty) 'search': q,
    }) as Map<String, dynamic>;

    return (res['items'] as List)
        .map((e) => Supplier.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Supplier> create({required String name, String? phone, String? address}) async {
    final res = await _api.post('/suppliers', {
      'name': name.trim(),
      if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
      if (address != null && address.trim().isNotEmpty) 'address': address.trim(),
    }) as Map<String, dynamic>;

    return Supplier.fromJson(res['supplier'] as Map<String, dynamic>);
  }

  Future<Supplier> update(String id, {required String name, String? phone, String? address}) async {
    final res = await _api.patch('/suppliers/$id', {
      'name': name.trim(),
      'phone': phone?.trim() ?? '',
      'address': address?.trim() ?? '',
    }) as Map<String, dynamic>;

    return Supplier.fromJson(res['supplier'] as Map<String, dynamic>);
  }

  Future<SupplierDetail> detail(String id) async {
    final res = await _api.get('/suppliers/$id') as Map<String, dynamic>;
    return SupplierDetail(
      supplier: Supplier.fromJson(res['supplier'] as Map<String, dynamic>),
      ledger: (res['ledger'] as List)
          .map((e) => LedgerEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<PaymentResult> addPayment(
    String supplierId, {
    required String clientRequestId,
    required double amount,
    required String method,
    String? note,
  }) async {
    final res = await _api.post('/suppliers/$supplierId/payments', {
      'clientRequestId': clientRequestId,
      'amount': amount,
      'method': method,
      if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
    }) as Map<String, dynamic>;

    final p = res['payment'] as Map<String, dynamic>;
    return PaymentResult(
      id: p['id'] as String,
      amount: (p['amount'] as num).toDouble(),
      duplicate: res['duplicate'] == true,
    );
  }
}
