import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/sheets/v4.dart';
import 'package:googleapis_auth/auth_io.dart';

class SaveService {
  static const _scopes = [SheetsApi.spreadsheetsReadonlyScope];
  static const _spreadsheetId = '1PbOqvtbjfB1tw1cvNYZYGWXnmhc0ezQQ9pzGR3P99PA';
  static const _range = 'save_money';

  /// Reads the `save_money` Google Sheet.
  ///
  /// Uses the bundled service account when `assets/credentials.json` holds a
  /// real `service_account` key; otherwise uses the signed-in Google user's
  /// OAuth token via [GoogleSignIn.instance.authorizationClient].
  static Future<List<List<Object?>>?> readSheet({
    bool interactive = false,
  }) async {
    final serviceAccount = await _tryLoadServiceAccount();
    if (serviceAccount != null) {
      final authClient = await clientViaServiceAccount(serviceAccount, _scopes);
      try {
        final sheetsApi = SheetsApi(authClient);
        final response = await sheetsApi.spreadsheets.values.get(
          _spreadsheetId,
          _range,
        );
        return response.values;
      } finally {
        authClient.close();
      }
    }

    return _readWithUserOAuth(interactive: interactive);
  }

  static Future<ServiceAccountCredentials?> _tryLoadServiceAccount() async {
    try {
      final raw = await rootBundle.loadString('assets/credentials.json');
      final decoded = json.decode(raw);
      if (decoded is Map<String, dynamic> &&
          decoded['type'] == 'service_account' &&
          decoded['private_key'] is String &&
          (decoded['private_key'] as String).isNotEmpty) {
        return ServiceAccountCredentials.fromJson(decoded);
      }
    } catch (_) {
      // Fall back to the signed-in Google user's OAuth token.
    }
    return null;
  }

  static Future<List<List<Object?>>?> _readWithUserOAuth({
    required bool interactive,
  }) async {
    final authClient = GoogleSignIn.instance.authorizationClient;
    Map<String, String>? headers;

    try {
      headers = await authClient.authorizationHeaders(
        _scopes,
        promptIfNecessary: interactive,
      );
    } catch (error) {
      debugPrint('Google Sheets OAuth authorization failed: $error');
      rethrow;
    }

    if (headers == null) {
      throw StateError(
        'Chưa được cấp quyền đọc Google Sheets. Mở mục Tiết kiệm để cấp quyền.',
      );
    }

    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 12),
        receiveTimeout: const Duration(seconds: 12),
      ),
    );
    final response = await dio.get<Map<String, dynamic>>(
      'https://sheets.googleapis.com/v4/spreadsheets/$_spreadsheetId/values/$_range',
      options: Options(headers: headers),
    );
    final rawValues = response.data?['values'];
    if (rawValues is! List) return const [];
    final rows = [
      for (final row in rawValues)
        if (row is List) List<Object?>.from(row),
    ];
    debugPrint('SaveService loaded ${rows.length} rows via user OAuth');
    return rows;
  }
}
