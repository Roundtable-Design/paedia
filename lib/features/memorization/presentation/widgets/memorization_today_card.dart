import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '/core/features/experimental_features.dart';
import 'package:paedia/features/memorization/presentation/memorization_providers.dart';

/// Entry card on the Today screen when scripture memorization is enabled.
class MemorizationTodayCard extends ConsumerWidget {
  const MemorizationTodayCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(experimentalFeaturesProvider).showScriptureMemorization) {
      return const SizedBox.shrink();
    }

    final progress = ref.watch(memorizationProgressProvider);
    final session = ref.watch(todayMemorizationSessionProvider);
    final passage = ref.watch(memorizationPassageProvider);
    final theme = Theme.of(context);

    final streakEnabled = progress.maybeWhen(
      data: (p) => p.preferences.streakEnabled,
      orElse: () => true,
    );
    final streak = progress.maybeWhen(
      data: (p) => p.streak.current,
      orElse: () => 0,
    );
    final minutes = session.maybeWhen(
      data: (s) => s.estimatedMinutes,
      orElse: () => 8,
    );
    final passageTitle = passage.maybeWhen(
      data: (p) => p.title,
      orElse: () => 'Your passage',
    );
    final remindersOn = progress.maybeWhen(
      data: (p) => p.reminderSettings.enabled,
      orElse: () => false,
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: () => context.go('/memorize'),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.psychology_outlined,
                      color: theme.colorScheme.primary),
                  const SizedBox(width: 8),
                  Text(
                    'Scripture memorization',
                    style: theme.textTheme.titleMedium,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                passageTitle,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
              if (!remindersOn) ...[
                const SizedBox(height: 4),
                TextButton(
                  onPressed: () => context.push('/memorize/settings'),
                  child: const Text('Turn on daily reminders'),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  if (streakEnabled)
                    Chip(
                      label: Text('$streak day streak'),
                      visualDensity: VisualDensity.compact,
                    ),
                  const Spacer(),
                  FilledButton(
                    onPressed: () => context.go('/memorize'),
                    child: Text("Start today's session (~${minutes}m)"),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
