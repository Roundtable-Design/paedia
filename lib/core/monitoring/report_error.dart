import 'app_monitoring.dart';

/// Report a caught error to Sentry/Crashlytics before showing user-facing UI.
Future<void> reportUserFacingError(
  Object error,
  StackTrace? stack, {
  String? context,
}) async {
  await recordError(error, stack, reason: context);
}
