import '../models/summary.dart';
import 'api_client.dart';

class SummaryService {
  final _api = ApiClient.instance;

  Future<DailySummary> today() async {
    final res = await _api.get('/sales/summary') as Map<String, dynamic>;
    return DailySummary.fromJson(res);
  }
}
