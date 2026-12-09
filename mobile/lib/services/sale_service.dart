import '../models/cart.dart';
import '../models/sale.dart';
import 'api_client.dart';

class SaleResult {
  const SaleResult({
    required this.id,
    required this.total,
    required this.duplicate,
  });
  final String id;
  final double total;
  final bool duplicate; // true if the server had already recorded this sale
}

class SaleService {
  final _api = ApiClient.instance;

  Future<SaleResult> create(Cart cart, {String? customer}) async {
    final res = await _api.post('/sales', {
      'clientRequestId': cart.clientRequestId,
      if (cart.customer != null)
        'customerId': cart.customer!.id
      else if (customer != null && customer.trim().isNotEmpty)
        'customer': customer.trim(),
      if (cart.discountRateBps != null)
        'discountRateBps': cart.discountRateBps
      else
        'discountAmount': cart.discountAmount,
      if (cart.payablePaisa > 0 && cart.paymentMethod != null)
        'paymentMethod': cart.paymentMethod,
      'expectedTotal': cart.payable,
      // Only ids and quantities are sent. The server looks up the prices itself.
      'items': [
        for (final line in cart.lines)
          {'productId': line.product.id, 'quantity': line.quantity},
      ],
    }) as Map<String, dynamic>;

    final sale = res['sale'] as Map<String, dynamic>;
    return SaleResult(
      id: sale['id'] as String,
      total: (sale['totalAmount'] as num).toDouble(),
      duplicate: res['duplicate'] == true,
    );
  }

  /// Staff only receive their own sales. Admin receives the whole shop's.
  Future<List<Sale>> list({String? from, String? to}) async {
    final res = await _api.get(
      '/sales',
      query: {'from': ?from, 'to': ?to, 'limit': '100'},
    ) as Map<String, dynamic>;

    return (res['items'] as List)
        .map((e) => Sale.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
