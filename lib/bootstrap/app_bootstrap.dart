import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:go_router/go_router.dart';

import '/backend/firebase/firebase_config.dart';
import '/core/analytics/app_analytics.dart';
import '/core/firebase/app_services.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/features/memorization/services/memorization_reminder_service.dart';

/// Shared startup sequence for production and tests.
Future<FFAppState> bootstrapPaedia() async {
  WidgetsFlutterBinding.ensureInitialized();
  GoRouter.optionURLReflectsImperativeAPIs = true;
  usePathUrlStrategy();

  await initFirebase();
  await initFirebaseServices();
  await AppAnalytics.initialize();
  await FlutterFlowTheme.initialize();

  final appState = FFAppState();
  await appState.initializePersistedState();
  await MemorizationReminderService.instance.initialize();
  return appState;
}
