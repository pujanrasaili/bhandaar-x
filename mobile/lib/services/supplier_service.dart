import '../models/supplier.dart';
import 'api_client.dart';

class SupplierService {
  final _api = ApiClient.instance;

  Future<List<Supplier>> list({String search = ''}) async {
    final term = search.trim();
    final res = await _api.get(
      '/suppliers',
      query: term.isEmpty ? null : {'search': term},
    ) as Map<String, dynamic>;
    return (res['items'] as List)
        .map((e) => Supplier.fromJson(e as Map<String, dynamic>))
        .toList();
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

  Future<Supplier> create({
    required String name,
    String? phone,
    String? address,
  }) async {
    final response = await _api.post(
      '/suppliers',
      _body(name, phone, address),
    ) as Map<String, dynamic>;

    return Supplier.fromJson(response['supplier'] as Map<String, dynamic>);
  }

  Future<void> update(
    String id, {
    required String name,
    String? phone,
    String? address,
  }) => _api.patch('/suppliers/$id', _body(name, phone, address));

  Map<String, dynamic> _body(String name, String? phone, String? address) => {
    'name': name.trim(),
    'phone': (phone ?? '').trim(),
    'address': (address ?? '').trim(),
  };

  /// Returns true when the server had already recorded this exact payment.
  Future<bool> pay({
    required String supplierId,
    required String requestId,
    required int amountPaisa,
    required String method,
    String? note,
  }) async {
    final res = await _api.post('/suppliers/$supplierId/payments', {
      'clientRequestId': requestId,
      'amount': amountPaisa / 100,
      'method': method,
      if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
    }) as Map<String, dynamic>;
    return res['duplicate'] == true;
  }
}
