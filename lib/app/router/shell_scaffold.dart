import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '/core/analytics/app_analytics.dart';
import '/core/features/experimental_features.dart';
import '/shared/layout/readable_content_width.dart';
import '/shared/widgets/offline_banner.dart';
import '/shared/widgets/paedia_bottom_nav.dart';

/// Bottom-nav shell for the main tabs (4 or 5 when memorization experiment is on).
class ShellScaffold extends ConsumerWidget {
  const ShellScaffold({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  void _onTabSelected(int navIndex, bool showMemorization) {
    final branchIndex = PaediaBottomNav.branchIndexForNavIndex(
      navIndex,
      showMemorization: showMemorization,
    );
    if (branchIndex != navigationShell.currentIndex) {
      HapticFeedback.selectionClick();
      AppAnalytics.logTabSelected(tab: PaediaBottomNav.labels[navIndex]);
      SemanticsService.announce(
        '${PaediaBottomNav.labels[navIndex]} tab selected',
        TextDirection.ltr,
      );
    }
    navigationShell.goBranch(
      branchIndex,
      initialLocation: branchIndex == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showMemorization =
        ref.watch(experimentalFeaturesProvider).showScriptureMemorization;

    return Scaffold(
      body: ReadableContentWidth(child: navigationShell),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const OfflineBanner(),
          PaediaBottomNav(
            currentIndex: navigationShell.currentIndex,
            showMemorizationTab: showMemorization,
            onTap: (index) => _onTabSelected(index, showMemorization),
          ),
        ],
      ),
    );
  }
}
