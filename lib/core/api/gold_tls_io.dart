import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/services.dart';

/// Configures [dio] to trust the bundled Sectigo Public Server Authentication
/// Root R46 + DV R36 intermediate certificate in addition to system roots.
///
/// Older Android images (such as Android 13 / WSA) do not include Sectigo's
/// newer Root R46 CA used by `https://api.btmc.vn`, causing BoringSSL to fail
/// with `CERTIFICATE_VERIFY_FAILED` even though the server certificate is valid.
Future<void> configureGoldTls(Dio dio) async {
  final certData = await rootBundle.load('assets/certs/sectigo_root_r46.pem');
  final pemBytes = certData.buffer.asUint8List(
    certData.offsetInBytes,
    certData.lengthInBytes,
  );
  dio.httpClientAdapter = IOHttpClientAdapter(
    createHttpClient: () {
      final context = SecurityContext(withTrustedRoots: true);
      context.setTrustedCertificatesBytes(pemBytes);
      return HttpClient(context: context);
    },
  );
}
