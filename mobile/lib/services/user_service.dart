import '../models/staff_user.dart';
import 'api_client.dart';

class UserService {
  final _api = ApiClient.instance;

  Future<List<StaffUser>> list() async {
    final res = await _api.get('/users') as Map<String, dynamic>;
    return (res['items'] as List)
        .map((e) => StaffUser.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> create({
    required String username,
    required String fullName,
    required String password,
  }) => _api.post('/users', {
    'username': username.trim().toLowerCase(),
    'fullName': fullName.trim(),
    'password': password,
  });

  Future<void> setActive(String id, bool isActive) =>
      _api.patch('/users/$id', {'isActive': isActive});
}
