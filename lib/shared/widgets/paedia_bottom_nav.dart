import 'package:flutter/material.dart';

/// Bottom navigation with accessible labels for main tabs.
class PaediaBottomNav extends StatelessWidget {
  const PaediaBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.showMemorizationTab = false,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final bool showMemorizationTab;

  static const tabKeys = [
    'Group',
    'Reflections',
    'Manual',
    'Profile',
    'Memorize'
  ];

  static const labels = [
    'Community',
    'Today',
    'Manuals',
    'Profile',
    'Memorize'
  ];

  int get _itemCount => showMemorizationTab ? 5 : 4;

  /// Maps bottom-nav index to [StatefulNavigationShell] branch index.
  static int branchIndexForNavIndex(int navIndex,
      {required bool showMemorization}) {
    if (!showMemorization) return navIndex;
    return navIndex;
  }

  /// Maps shell branch index to bottom-nav highlight index.
  static int navIndexForBranchIndex(int branchIndex,
      {required bool showMemorization}) {
    if (!showMemorization && branchIndex >= 4) return 1;
    return branchIndex.clamp(0, showMemorization ? 4 : 3);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final borderColor = theme.dividerColor;
    final highlightIndex = navIndexForBranchIndex(currentIndex,
        showMemorization: showMemorizationTab);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(top: BorderSide(color: borderColor)),
      ),
      child: Semantics(
        container: true,
        label: 'Main navigation',
        child: BottomNavigationBar(
          currentIndex: highlightIndex,
          onTap: onTap,
          elevation: 0,
          backgroundColor: Colors.transparent,
          selectedItemColor: theme.colorScheme.primary,
          unselectedItemColor:
              theme.colorScheme.onSurface.withValues(alpha: 0.55),
          showSelectedLabels: true,
          showUnselectedLabels: true,
          type: BottomNavigationBarType.fixed,
          selectedFontSize: 12,
          unselectedFontSize: 12,
          iconSize: 24,
          enableFeedback: false,
          items: List.generate(_itemCount, (index) {
            final selected = index == highlightIndex;
            final navId = 'nav_${tabKeys[index].toLowerCase()}';
            return BottomNavigationBarItem(
              icon: Semantics(
                identifier: navId,
                selected: selected,
                label: labels[index],
                child: Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 2),
                  child: Icon(_iconForIndex(index), size: 24),
                ),
              ),
              label: labels[index],
              tooltip: labels[index],
            );
          }),
        ),
      ),
    );
  }

  IconData _iconForIndex(int index) {
    switch (index) {
      case 0:
        return Icons.groups_outlined;
      case 1:
        return Icons.today_outlined;
      case 2:
        return Icons.menu_book_outlined;
      case 3:
        return Icons.person_outline;
      case 4:
        return Icons.psychology_outlined;
      default:
        return Icons.circle_outlined;
    }
  }
}
