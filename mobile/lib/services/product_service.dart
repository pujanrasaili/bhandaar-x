import '../models/product.dart';
import '../models/stock_movement.dart';
import 'api_client.dart';

class ProductService {
  final _api = ApiClient.instance;

  Future<List<Product>> list({String search = '', bool lowStockOnly = false}) async {
    final res = await _api.get('/products', query: {
      if (search.trim().isNotEmpty) 'search': search.trim(),
      if (lowStockOnly) 'lowStock': 'true',
      'limit': '100',
    }) as Map<String, dynamic>;

    return (res['items'] as List)
        .map((e) => Product.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> create(Map<String, dynamic> data) => _api.post('/products', data);
  Future<void> update(String id, Map<String, dynamic> data) => _api.patch('/products/$id', data);
  Future<void> archive(String id) => _api.delete('/products/$id');

  Future<List<StockMovement>> movements(String productId) async {
    final res = await _api.get('/products/$productId/movements', query: {'limit': '100'})
        as Map<String, dynamic>;
    return (res['items'] as List)
        .map((e) => StockMovement.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
