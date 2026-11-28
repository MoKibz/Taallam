import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'invitation_expired.dart';
export 'invitation_expired.dart';

bool get nativeInvitationSupported => true;
_InviteTransport? _transport;

const _invitationKey = 'madrasa-demo-invitation-v1';

Future<Duration?> restoreInvitation(Uri origin) async {
  if (origin.scheme != 'https' || origin.userInfo.isNotEmpty) return null;
  try {
    final preferences = SharedPreferencesAsync();
    final saved = await preferences.getString(_invitationKey);
    if (saved == null) return null;
    final entry = jsonDecode(saved);
    if (entry is Map && entry['origin'] == origin.origin) {
      final value = entry['cookie'];
      final until = entry['expires'];
      if (value is String &&
          until is int &&
          RegExp(r'^[0-9]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+$').hasMatch(value)) {
        final expires = DateTime.fromMillisecondsSinceEpoch(until);
        final ttl = expires.difference(DateTime.now());
        if (ttl > Duration.zero) {
          _activateInvitation(origin, value, expires);
          return ttl;
        }
      }
    }
    await preferences.remove(_invitationKey);
  } catch (_) {
    // An unreadable or unsupported preferences store falls back to code entry.
  }
  return null;
}

void _activateInvitation(Uri origin, String value, DateTime expires) {
  final gate = _transport ??= _InviteTransport();
  gate.origin = origin;
  gate.value = value;
  gate.expires = expires;
  HttpOverrides.global = gate;
}

Future<Duration> redeemInvitation(Uri origin, String code) async {
  if (origin.scheme != 'https') throw StateError('HTTPS required');
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 12);
  try {
    final request = await client.postUrl(origin.resolve('/invite'));
    request.followRedirects = false;
    request.headers.contentType = ContentType(
      'application',
      'x-www-form-urlencoded',
    );
    request.add(utf8.encode(Uri(queryParameters: {'code': code}).query));
    final response = await request.close().timeout(const Duration(seconds: 15));
    await response.drain<void>();
    if (response.statusCode != HttpStatus.seeOther) {
      throw StateError('Invitation declined');
    }
    final cookie = response.cookies.firstWhere(
      (c) =>
          c.name == '__Host-madrasa_demo' &&
          c.secure &&
          c.httpOnly &&
          c.path == '/' &&
          c.domain == null,
    );
    final ttl = Duration(seconds: cookie.maxAge ?? 28800);
    if (ttl <= Duration.zero) throw StateError('Expired invitation');
    final expires = DateTime.now().add(ttl);
    _activateInvitation(origin, cookie.value, expires);
    try {
      await SharedPreferencesAsync().setString(
        _invitationKey,
        jsonEncode({
          'origin': origin.origin,
          'cookie': cookie.value,
          'expires': expires.millisecondsSinceEpoch,
        }),
      );
    } catch (_) {
      // The current invitation is usable even if it cannot be saved locally.
    }
    return ttl;
  } finally {
    client.close(force: true);
  }
}

Future<String> redeemDemoRole(Uri origin, String role) async {
  if (!const {'teacher', 'student', 'parent'}.contains(role)) {
    throw ArgumentError.value(role, 'role');
  }
  final gate = _transport;
  if (gate == null ||
      origin.userInfo.isNotEmpty ||
      origin.origin != gate.origin.origin ||
      !DateTime.now().isBefore(gate.expires)) {
    throw const DemoInvitationExpired();
  }

  final client = HttpClient()..connectionTimeout = const Duration(seconds: 12);
  try {
    final request = await client.postUrl(origin.resolve('/invite'));
    request.followRedirects = false;
    request.cookies.add(Cookie('__Host-madrasa_demo', gate.value));
    request.headers.set('Origin', origin.origin);
    request.headers.contentType = ContentType(
      'application',
      'x-www-form-urlencoded',
    );
    request.add(utf8.encode(Uri(queryParameters: {'demo_role': role}).query));
    final response = await request.close().timeout(const Duration(seconds: 15));
    if (response.statusCode == HttpStatus.unauthorized) {
      gate.expires = DateTime.now();
      try {
        await SharedPreferencesAsync().remove(_invitationKey);
      } finally {
        throw const DemoInvitationExpired();
      }
    }
    if (response.statusCode != HttpStatus.ok) {
      throw StateError('Demo sign-in declined');
    }
    final body = await utf8.decoder
        .bind(response)
        .join()
        .timeout(const Duration(seconds: 15));
    final result = jsonDecode(body);
    final token = result is Map ? result['refresh_token'] : null;
    if (token is! String || token.isEmpty) throw StateError('Missing session');
    return token;
  } finally {
    client.close(force: true);
  }
}

class _InviteTransport extends HttpOverrides {
  late Uri origin;
  late String value;
  late DateTime expires;
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      _InviteClient(super.createHttpClient(context), this);

  bool applies(Uri url) =>
      url.scheme == 'https' &&
      url.userInfo.isEmpty &&
      url.host == origin.host &&
      // dart:io converts a wss URL with an implicit port to https:0 for
      // the upgrade. Its HttpClient then connects to the HTTPS default.
      (url.port == 0 ? HttpClient.defaultHttpsPort : url.port) == origin.port &&
      (url.path.startsWith('/api/') || url.path.startsWith('/call/')) &&
      DateTime.now().isBefore(expires);
}

// Supabase and LiveKit open their own HTTP and WebSocket clients. Limit the
// shared invitation to the gated HTTPS origin, including WebSocket upgrades.
class _InviteClient implements HttpClient {
  _InviteClient(this.inner, this.gate);
  final HttpClient inner;
  final _InviteTransport gate;
  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async {
    final request = await inner.openUrl(method, url);
    if (gate.applies(url)) {
      request.followRedirects = false;
      request.cookies.add(Cookie('__Host-madrasa_demo', gate.value));
    }
    return request;
  }

  @override
  Future<HttpClientRequest> open(
    String method,
    String host,
    int port,
    String path,
  ) => inner.open(method, host, port, path);
  @override
  Future<HttpClientRequest> getUrl(Uri url) => openUrl('GET', url);
  @override
  Future<HttpClientRequest> get(String host, int port, String path) =>
      inner.get(host, port, path);
  @override
  Future<HttpClientRequest> postUrl(Uri url) => openUrl('POST', url);
  @override
  Future<HttpClientRequest> post(String host, int port, String path) =>
      inner.post(host, port, path);
  @override
  Future<HttpClientRequest> putUrl(Uri url) => openUrl('PUT', url);
  @override
  Future<HttpClientRequest> put(String host, int port, String path) =>
      inner.put(host, port, path);
  @override
  Future<HttpClientRequest> deleteUrl(Uri url) => openUrl('DELETE', url);
  @override
  Future<HttpClientRequest> delete(String host, int port, String path) =>
      inner.delete(host, port, path);
  @override
  Future<HttpClientRequest> patchUrl(Uri url) => openUrl('PATCH', url);
  @override
  Future<HttpClientRequest> patch(String host, int port, String path) =>
      inner.patch(host, port, path);
  @override
  Future<HttpClientRequest> headUrl(Uri url) => openUrl('HEAD', url);
  @override
  Future<HttpClientRequest> head(String host, int port, String path) =>
      inner.head(host, port, path);
  @override
  Duration get idleTimeout => inner.idleTimeout;
  @override
  set idleTimeout(Duration value) => inner.idleTimeout = value;
  @override
  Duration? get connectionTimeout => inner.connectionTimeout;
  @override
  set connectionTimeout(Duration? value) => inner.connectionTimeout = value;
  @override
  int? get maxConnectionsPerHost => inner.maxConnectionsPerHost;
  @override
  set maxConnectionsPerHost(int? value) => inner.maxConnectionsPerHost = value;
  @override
  bool get autoUncompress => inner.autoUncompress;
  @override
  set autoUncompress(bool value) => inner.autoUncompress = value;
  @override
  String? get userAgent => inner.userAgent;
  @override
  set userAgent(String? value) => inner.userAgent = value;
  @override
  set authenticate(Future<bool> Function(Uri, String, String?)? value) =>
      inner.authenticate = value;
  @override
  set connectionFactory(
    Future<ConnectionTask<Socket>> Function(Uri, String?, int?)? value,
  ) => inner.connectionFactory = value;
  @override
  set findProxy(String Function(Uri)? value) => inner.findProxy = value;
  @override
  set authenticateProxy(
    Future<bool> Function(String, int, String, String?)? value,
  ) => inner.authenticateProxy = value;
  @override
  set badCertificateCallback(
    bool Function(X509Certificate, String, int)? value,
  ) => inner.badCertificateCallback = value;
  @override
  set keyLog(void Function(String)? value) => inner.keyLog = value;
  @override
  void addCredentials(
    Uri url,
    String realm,
    HttpClientCredentials credentials,
  ) => inner.addCredentials(url, realm, credentials);
  @override
  void addProxyCredentials(
    String host,
    int port,
    String realm,
    HttpClientCredentials credentials,
  ) => inner.addProxyCredentials(host, port, realm, credentials);
  @override
  void close({bool force = false}) => inner.close(force: force);
}
