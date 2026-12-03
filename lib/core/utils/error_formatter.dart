/// Translates technical exceptions (HTTP client errors, Supabase/PostgREST errors,
/// storage exceptions) into plain, actionable user-facing messages without
/// exposing internal URLs, endpoints, or stack details.
class ErrorFormatter {
  static const String networkUnavailableMessage =
      'Unable to reach the Waitaki Network right now. Please check your internet connection and try again.';

  static const String sessionExpiredMessage =
      'Your session has expired. Please sign in again.';

  static const String permissionDeniedMessage =
      'You do not have permission to perform this action.';

  static String friendlyMessage(Object error, {String? fallback}) {
    final raw = error.toString();
    final lower = raw.toLowerCase();

    if (_isNetworkError(lower)) {
      return networkUnavailableMessage;
    }

    if (lower.contains('jwt expired') ||
        lower.contains('invalid refresh token') ||
        lower.contains('must be logged in') ||
        lower.contains('user not logged in') ||
        lower.contains('session missing')) {
      return sessionExpiredMessage;
    }

    if (lower.contains('42501') ||
        lower.contains('permission denied') ||
        lower.contains('row-level security')) {
      return permissionDeniedMessage;
    }

    if (lower.contains('http://') ||
        lower.contains('https://') ||
        lower.contains('/rest/v1/') ||
        lower.contains('clientexception') ||
        lower.contains('postgrestexception') ||
        lower.contains('storageexception') ||
        lower.contains('authapiexception')) {
      return fallback ?? 'Something went wrong. Please try again.';
    }

    return fallback ?? 'Something went wrong. Please try again.';
  }

  static bool _isNetworkError(String lower) {
    return lower.contains('clientexception') ||
        lower.contains('failed to fetch') ||
        lower.contains('socketexception') ||
        lower.contains('handshakeexception') ||
        lower.contains('timeoutexception') ||
        lower.contains('xmlhttprequest') ||
        lower.contains('networkerror') ||
        lower.contains('connection refused') ||
        lower.contains('connection reset') ||
        lower.contains('connection closed') ||
        lower.contains('uri=http');
  }
}
