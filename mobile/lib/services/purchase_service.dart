import 'api_client.dart';

class PurchaseLineInput {
  const PurchaseLineInput({
    required this.productId,
    required this.quantity,
    required this.unitCostPaisa,
  });
  final String productId;
  final int quantity;
  final int unitCostPaisa;
}

class PurchaseResult {
  const PurchaseResult({
    required this.total,
    required this.due,
    required this.duplicate,
  });
  final double total;
  final double due;
  final bool duplicate; // true if the server had already recorded this purchase
}

class PurchaseService {
  final _api = ApiClient.instance;

  Future<PurchaseResult> create({
    required String supplierId,
    required String requestId,
    required List<PurchaseLineInput> lines,
    required int paidPaisa,
    String? paymentMethod,
  }) async {
    final res = await _api.post('/purchases', {
      'clientRequestId': requestId,
      'supplierId': supplierId,
      if (paidPaisa > 0) 'paidAmount': paidPaisa / 100,
      if (paidPaisa > 0 && paymentMethod != null)
        'paymentMethod': paymentMethod,
      'items': [
        for (final l in lines)
          {
            'productId': l.productId,
            'quantity': l.quantity,
            'unitCost': l.unitCostPaisa / 100,
          },
      ],
    }) as Map<String, dynamic>;

    final p = res['purchase'] as Map<String, dynamic>;
    return PurchaseResult(
      total: (p['totalAmount'] as num).toDouble(),
      due: (p['dueAmount'] as num).toDouble(),
      duplicate: res['duplicate'] == true,
    );
  }
}
