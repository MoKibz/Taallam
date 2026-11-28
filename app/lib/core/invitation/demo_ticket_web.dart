import 'dart:js_interop';

@JS('sessionStorage.getItem')
external JSString? _get(String key);
@JS('sessionStorage.removeItem')
external void _remove(String key);
@JS('location.replace')
external void _replace(String url);

String? takeDemoTicket() {
  const key = 'madrasa-demo-ticket';
  final ticket = _get(key)?.toDart;
  _remove(key);
  return ticket;
}

void returnToDemoChooser() => _replace('/?signin=failed');
