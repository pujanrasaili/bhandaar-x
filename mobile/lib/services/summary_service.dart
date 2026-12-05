import '../models/day_total.dart';
import '../models/summary.dart';
import 'api_client.dart';

class SummaryService {
  final _api = ApiClient.instance;

  Future<DailySummary> today() async {
    final res = await _api.get('/sales/summary') as Map<String, dynamic>;
    return DailySummary.fromJson(res);
  }

  Future<List<DayTotal>> trend() async {
    final res = await _api.get('/sales/trend') as Map<String, dynamic>;
    return (res['days'] as List)
        .map((e) => DayTotal.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
