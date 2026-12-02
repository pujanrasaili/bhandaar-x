import 'api_client.dart';

class PurchaseItemInput {
  const PurchaseItemInput({
    required this.productId,
    required this.quantity,
    required this.unitCost,
  });

  final String productId;
  final int quantity;
  final double unitCost;

  Map<String, dynamic> toJson() => {
        'productId': productId,
        'quantity': quantity,
        'unitCost': unitCost,
      };
}

class PurchaseResult {
  const PurchaseResult({
    required this.id,
    required this.totalAmount,
    required this.dueAmount,
    required this.duplicate,
  });

  final String id;
  final double totalAmount;
  final double dueAmount;
  final bool duplicate;
}

class PurchaseService {
  final _api = ApiClient.instance;

  Future<PurchaseResult> create({
    required String clientRequestId,
    required String supplierId,
    required double paidAmount,
    required List<PurchaseItemInput> items,
  }) async {
    final res = await _api.post('/purchases', {
      'clientRequestId': clientRequestId,
      'supplierId': supplierId,
      'paidAmount': paidAmount,
      'items': [for (final i in items) i.toJson()],
    }) as Map<String, dynamic>;

    final p = res['purchase'] as Map<String, dynamic>;
    return PurchaseResult(
      id: p['id'] as String,
      totalAmount: (p['totalAmount'] as num).toDouble(),
      dueAmount: (p['dueAmount'] as num).toDouble(),
      duplicate: res['duplicate'] == true,
    );
  }
}
