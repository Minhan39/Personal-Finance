import 'package:flutter/foundation.dart';
import 'package:personal_finance/core/api/api_client.dart';
import 'package:personal_finance/core/api/api_endpoints.dart';
import 'package:personal_finance/core/api/gold_tls_stub.dart'
    if (dart.library.io) 'package:personal_finance/core/api/gold_tls_io.dart';

import '../core/api/api_environment.dart';
import '../models/gold.dart';

class GoldService {
  static final ApiClient _client = ApiClient(ApiDomain.gold);
  static Future<void>? _tlsInit;

  static Future<List<Gold>> getGolds() async {
    _tlsInit ??= configureGoldTls(_client.dio);
    await _tlsInit;

    final response = await _client.dio.get(
      GoldEndpoints.price,
      queryParameters: {'key': '3kd8ub1llcg9t45hnoh8hmn7t5kc2v'},
    );

    final List list = response.data['DataList']['Data'];
    debugPrint('GoldService loaded ${list.length} gold rows');

    return list.map((e) => Gold.fromMap(e as Map<String, dynamic>)).toList();
  }
}
