import 'package:supabase_flutter/supabase_flutter.dart';

/// Share the current page request between the translation panel and word taps.
class FoundationPage {
  static int? _page;
  static Future<Map>? _request;
  static DateTime _refreshAfter = DateTime.now();

  static Future<Map> read(int page) {
    if (_page == page &&
        _request != null &&
        DateTime.now().isBefore(_refreshAfter)) {
      return _request!;
    }
    _refreshAfter = DateTime.now().add(const Duration(minutes: 10));
    _page = page;
    return _request = _load(page);
  }

  static Future<Map> _load(int page) async {
    try {
      final result = await Supabase.instance.client.functions
          .invoke('quran-page', body: {'page': page})
          .timeout(const Duration(seconds: 8));
      if (result.status == 200 && result.data is Map) return result.data as Map;
    } catch (_) {
      // The licensed local edition remains available when the service is offline.
    }
    if (_page == page) {
      _refreshAfter = DateTime.now().add(const Duration(seconds: 30));
    }
    return const {};
  }
}
