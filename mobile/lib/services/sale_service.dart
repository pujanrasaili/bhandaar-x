import '../models/cart.dart';
import 'api_client.dart';

class SaleResult {
  const SaleResult({required this.id, required this.total, required this.duplicate});
  final String id;
  final double total;
  final bool duplicate; // true if the server had already recorded this sale
}

class SaleService {
  final _api = ApiClient.instance;

  Future<SaleResult> create(Cart cart, {String? customer}) async {
    final res = await _api.post('/sales', {
      'clientRequestId': cart.clientRequestId,
      if (customer != null && customer.trim().isNotEmpty) 'customer': customer.trim(),
      // Only ids and quantities are sent. The server looks up the prices itself.
      'items': [
        for (final line in cart.lines) {'productId': line.product.id, 'quantity': line.quantity},
      ],
    }) as Map<String, dynamic>;

    final sale = res['sale'] as Map<String, dynamic>;
    return SaleResult(
      id: sale['id'] as String,
      total: (sale['totalAmount'] as num).toDouble(),
      duplicate: res['duplicate'] == true,
    );
  }
}
