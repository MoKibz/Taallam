import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// iOS delivers the current address asynchronously, including after a renewal.
class PupilCallAlerts {
  static const _channel = MethodChannel('madrasa/pupil_call_alerts');
  final SupabaseClient client;
  final String? userId;

  PupilCallAlerts(this.client) : userId = client.auth.currentUser?.id;

  bool get _supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS && userId != null;

  Future<void> register() async {
    if (!_supported) return;
    _channel.setMethodCallHandler((call) async {
      if (call.method != 'registered' ||
          client.auth.currentUser?.id != userId) {
        return;
      }
      final address = Map<String, dynamic>.from(call.arguments as Map);
      try {
        await client.rpc(
          'register_call_alert_device',
          params: {
            'p_token': address['token'],
            'p_environment': address['environment'],
          },
        );
      } on Exception {
        // Re-register on foreground after a network failure.
      }
    });
    try {
      await _channel.invokeMethod<void>('register');
    } on PlatformException {
      // The realtime incoming screen still works while the app is open.
    } on MissingPluginException {
      // Some runners only provide the Flutter UI.
    }
  }

  void dispose() {
    if (_supported) _channel.setMethodCallHandler(null);
  }
}
