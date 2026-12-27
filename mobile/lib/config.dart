import 'package:flutter/foundation.dart' show kIsWeb;

/// Where the API lives.
///
/// On web the app is served by the same Worker that answers the API, so the
/// base URL is whatever origin the page was loaded from - no build-time
/// constant, and it keeps working on the custom domain and on workers.dev.
/// On a phone there is no page origin, so it falls back to the live host, and
/// --dart-define=CUPCAKE_API_URL=... overrides both.
class AppConfig {
  static const String _override = String.fromEnvironment('CUPCAKE_API_URL', defaultValue: '');
  static const String _liveHost = 'https://cupcake.ziad.dpdns.org';

  static String get apiBaseUrl {
    if (_override.isNotEmpty) return _override;
    if (kIsWeb) return Uri.base.origin;
    return _liveHost;
  }

  /// Sockets are gone (a Worker cannot host Socket.IO); kept so nothing that
  /// still references it breaks the build.
  static String get socketUrl => apiBaseUrl;
}
