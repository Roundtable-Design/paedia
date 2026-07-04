// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;

Future<bool> requestWebNotificationPermission() async {
  if (!html.Notification.supported) return false;
  final permission = await html.Notification.requestPermission();
  return permission == 'granted';
}

Future<void> showWebNotification({
  required String title,
  required String body,
}) async {
  if (!html.Notification.supported) return;
  if (html.Notification.permission != 'granted') return;
  html.Notification(title, body: body);
}
