import 'dart:convert';
import 'dart:io';

import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'core/app.dart';

Future<void> main() async {
  LucideIcons.forceCompileTimeTreeShaking();
  final relay = Uri.parse(const String.fromEnvironment('SUPABASE_URL'));
  final certificate = base64Decode(
    const String.fromEnvironment('PRIVATE_RELAY_CERT'),
  );
  HttpOverrides.global = _PrivateRelayTrust(relay, certificate);
  await launchMadrasa(family: true);
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
  try {
    final request = await client.getUrl(
      relay.replace(path: '${relay.path}/auth/v1/health'),
    );
    final response = await request.close();
    await response.drain<void>();
    print('Private Taallam backend health: ${response.statusCode}');
  } on Exception catch (error) {
    print('Private Taallam backend health unavailable: ${error.runtimeType}');
  } finally {
    client.close(force: true);
  }
}

class _PrivateRelayTrust extends HttpOverrides {
  _PrivateRelayTrust(this.relay, this.certificate);

  final Uri relay;
  final List<int> certificate;

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final client = super.createHttpClient(context);
    client.badCertificateCallback = (server, host, port) =>
        host == relay.host &&
        port == relay.port &&
        base64Encode(server.der) == base64Encode(certificate);
    return client;
  }
}
