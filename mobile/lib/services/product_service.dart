import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../models/product.dart';
import '../models/stock_movement.dart';
import 'api_client.dart';
import 'api_exception.dart';

class ProductService {
  final _api = ApiClient.instance;

  Future<List<Product>> list({
    String search = '',
    bool lowStockOnly = false,
  }) async {
    final res = await _api.get(
      '/products',
      query: {
        if (search.trim().isNotEmpty) 'search': search.trim(),
        if (lowStockOnly) 'lowStock': 'true',
        'limit': '100',
      },
    ) as Map<String, dynamic>;

    return (res['items'] as List)
        .map((e) => Product.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<String> uploadImage(XFile file) async {
    final sig =
        await _api.get('/products/upload-signature') as Map<String, dynamic>;
    final cloudName = sig['cloudName'] as String;
    final host = Uri(
      scheme: 'https',
      host:
          'api.'
          'cloudinary.com',
    ).toString();
    final uri = Uri.parse('$host/v1_1/$cloudName/image/upload');

    final request = http.MultipartRequest('POST', uri)
      ..fields['api_key'] = sig['apiKey'].toString()
      ..fields['timestamp'] = sig['timestamp'].toString()
      ..fields['folder'] = sig['folder'].toString()
      ..fields['signature'] = sig['signature'].toString()
      ..files.add(await http.MultipartFile.fromPath('file', file.path));

    final streamed = await request.send().timeout(const Duration(seconds: 30));
    final body = await streamed.stream.bytesToString();
    if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
      throw const ApiException(
        'Photo upload failed. Check internet and try again.',
      );
    }
    final parsed = jsonDecode(body) as Map<String, dynamic>;
    return parsed['secure_url'] as String;
  }

  Future<Product> create(Map<String, dynamic> data) async {
    final response = await _api.post('/products', data) as Map<String, dynamic>;

    return Product.fromJson(response['product'] as Map<String, dynamic>);
  }

  Future<void> update(String id, Map<String, dynamic> data) =>
      _api.patch('/products/$id', data);
  Future<void> archive(String id) => _api.delete('/products/$id');

  Future<List<StockMovement>> movements(String productId) async {
    final res = await _api.get(
      '/products/$productId/movements',
      query: {'limit': '100'},
    ) as Map<String, dynamic>;
    return (res['items'] as List)
        .map((e) => StockMovement.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
