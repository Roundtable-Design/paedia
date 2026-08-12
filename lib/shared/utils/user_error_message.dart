/// Maps thrown errors to copy suitable for end users.
String userFriendlyError(Object error) {
  final message = error.toString().toLowerCase();

  if (message.contains('blocked_by_client') ||
      message.contains('blocked by client') ||
      message.contains('err_blocked_by_client')) {
    return 'A browser extension may be blocking Firebase. '
        'Try disabling ad blockers for staging.paedia.co and reload.';
  }
  if (message.contains('network') ||
      message.contains('socket') ||
      message.contains('connection') ||
      message.contains('offline') ||
      message.contains('timed out') ||
      message.contains('timeout')) {
    return 'Check your internet connection and try again.';
  }
  if (message.contains('app check') || message.contains('app-check')) {
    return 'This site could not verify the app with Firebase. '
        'Try a hard refresh; if it persists, contact support.';
  }
  if (message.contains('permission') || message.contains('denied')) {
    return 'You do not have permission to view this content. '
        'Try signing out and back in, or complete profile setup.';
  }
  if (message.contains('not found') ||
      message.contains('no document') ||
      message.contains('null is not a subtype')) {
    return 'Your profile could not be found. Complete setup to continue.';
  }
  if (message.contains('unavailable')) {
    return 'This service is temporarily unavailable. Please try again shortly.';
  }

  return 'Something went wrong. Please try again.';
}
