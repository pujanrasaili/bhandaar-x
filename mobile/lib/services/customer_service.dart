import '../models/customer.dart';
import 'api_client.dart';

class CustomerService {
  final ApiClient _api = ApiClient.instance;

  Future<CustomerPage<Customer>> list({
    String search = '',
    int page = 1,
    int limit = 50,
  }) async {
    final response = await _api.get(
      '/customers',
      query: {
        if (search.trim().isNotEmpty) 'search': search.trim(),
        'page': page.toString(),
        'limit': limit.toString(),
      },
    );

    return CustomerPage<Customer>.fromJson(
      response as Map<String, dynamic>,
      Customer.fromJson,
    );
  }

  Future<Customer> getOne(String id) async {
    final response = await _api.get('/customers/${Uri.encodeComponent(id)}');

    return Customer.fromJson(response['customer'] as Map<String, dynamic>);
  }

  Future<Customer> create({
    required String name,
    String? phone,
    String? address,
  }) async {
    final response = await _api.post('/customers', {
      'name': name.trim(),
      if (phone != null) 'phone': phone.trim(),
      if (address != null) 'address': address.trim(),
    });

    return Customer.fromJson(response['customer'] as Map<String, dynamic>);
  }

  Future<Customer> update(
    String id, {
    required String name,
    String? phone,
    String? address,
  }) async {
    final response = await _api.patch('/customers/${Uri.encodeComponent(id)}', {
      'name': name.trim(),
      if (phone != null) 'phone': phone.trim(),
      if (address != null) 'address': address.trim(),
    });

    return Customer.fromJson(response['customer'] as Map<String, dynamic>);
  }

  Future<CustomerPage<CustomerSale>> getSales(
    String customerId, {
    int page = 1,
    int limit = 50,
  }) async {
    final response = await _api.get(
      '/customers/${Uri.encodeComponent(customerId)}/sales',
      query: {'page': page.toString(), 'limit': limit.toString()},
    );

    return CustomerPage<CustomerSale>.fromJson(
      response as Map<String, dynamic>,
      CustomerSale.fromJson,
    );
  }
}
