import 'package:flutter/foundation.dart';

/// Configuration for Supabase Backend optimized for Desktop & Web
class SupabaseConfig {
  // Can be provided via `--dart-define=SUPABASE_URL=...` or replaced directly here:
  static const String _defaultUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://qehluoctztbjgtijhjir.supabase.co',
  );

  // Modern publishable key support with backward compatibility for legacy anon key
  static const String _defaultPublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: String.fromEnvironment(
      'SUPABASE_ANON_KEY',
      defaultValue:
          'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InFlaGx1b2N0enRiamd0aWpoamlyIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTI2MTk4NjUsImV4cCI6MjEwODE5NTg2NX0.BmLMMLDYZqHIjHGLOnuVvkXcTYzrgz_oI7-_J0jxp3c',
    ),
  );

  /// Clean and normalize URL (trims whitespace and removes trailing slashes)
  static String _sanitizeUrl(String url) {
    return url.trim().replaceAll(RegExp(r'/+$'), '');
  }

  /// Active Supabase Project URL
  static String get url => _sanitizeUrl(_defaultUrl);

  /// Supabase API Key (backward-compatible with both publishableKey and legacy anonKey)
  static String get publishableKey => _defaultPublishableKey;
  static String get anonKey => _defaultPublishableKey;

  /// Check whether credentials have been customized away from placeholder defaults
  static bool get isConfigured {
    final u = url;
    final k = publishableKey.trim();
    return u.isNotEmpty &&
        !u.contains('your-project-ref') &&
        k.isNotEmpty &&
        !k.contains('your-publishable-key') &&
        !k.contains('your-anon-key');
  }

  /// Returns true if running in a web browser
  static bool get isWeb => kIsWeb;

  /// Returns true if running on native desktop (Windows, macOS, Linux)
  static bool get isDesktop {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.linux;
  }

  /// Production web hosting URL on GitHub Pages
  static const String productionWebUrl = String.fromEnvironment(
    'APP_WEB_URL',
    defaultValue:
        'https://waitakioldboysnetwork.github.io/WaitakiOldBoysNetworkFrontend/',
  );

  /// Authentication callback / redirect URL for OAuth, Email Confirmation, and Magic Links.
  /// Uses the current web origin when running in a browser, falling back to productionWebUrl.
  static String get authCallbackUrl {
    if (kIsWeb) {
      try {
        final base = Uri.base;
        if (base.scheme == 'http' || base.scheme == 'https') {
          return '${base.origin}${base.path}';
        }
      } catch (_) {}
    }
    return productionWebUrl;
  }

  /// Storage Bucket and Folder Names
  static const String storageBucket = 'media';
  static const String avatarFolder = 'avatars';
  static const String bannerFolder = 'banners';
  static const String postFolder = 'posts';
}
