import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '/shared/theme/paedia_theme.dart';
import '/shared/theme/paedia_tokens.dart';
import '/shared/widgets/empty_state.dart';

/// Dev/QA screen for visually auditing light vs dark theme coverage.
///
/// Enable via Profile → Experimental → Theme audit, then open the audit screen.
/// Compare each row side-by-side (or stacked on narrow screens) and look for
/// hard-coded colors, low contrast, or components that look identical across themes.
class ThemeAuditScreen extends StatelessWidget {
  const ThemeAuditScreen({super.key});

  static const routeName = 'ThemeAudit';
  static const routePath = '/dev/theme-audit';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: const Text('Theme audit'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Theme audit',
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            'Each section shows the same widgets in light and dark. '
            'Mismatched styling, invisible text, or identical panels usually '
            'mean a hard-coded color or missing Theme.of(context) usage.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 24),
          _AuditSection(
            title: 'Surfaces & typography',
            builder: (context) => _SurfacesTypographyPreview(),
          ),
          _AuditSection(
            title: 'Buttons',
            builder: (context) => _ButtonsPreview(),
          ),
          _AuditSection(
            title: 'Inputs',
            builder: (context) => _InputsPreview(),
          ),
          _AuditSection(
            title: 'Cards & chips',
            builder: (context) => _CardsChipsPreview(),
          ),
          _AuditSection(
            title: 'List tiles & dividers',
            builder: (context) => _ListTilesPreview(),
          ),
          _AuditSection(
            title: 'Programme tokens',
            builder: (context) => _ProgrammeTokensPreview(),
          ),
          _AuditSection(
            title: 'Empty state',
            builder: (context) => EmptyState(
              title: 'Nothing here yet',
              message: 'Example empty state copy.',
              actionLabel: 'Retry',
              onAction: () {},
            ),
          ),
          _AuditSection(
            title: 'Dialog (tap to preview)',
            builder: (context) => OutlinedButton(
              onPressed: () => _showSampleDialog(context),
              child: const Text('Show sample dialog'),
            ),
          ),
          _AuditSection(
            title: 'Snack bar (tap to preview)',
            builder: (context) => OutlinedButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Sample snack bar')),
                );
              },
              child: const Text('Show sample snack bar'),
            ),
          ),
        ],
      ),
    );
  }

  static Future<void> _showSampleDialog(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sample dialog'),
        content: const Text(
          'Dialog background, title, and body text should respect the active theme.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }
}

class _AuditSection extends StatelessWidget {
  const _AuditSection({
    required this.title,
    required this.builder,
  });

  final String title;
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleMedium),
          const SizedBox(height: 12),
          _DualThemePreview(builder: builder),
        ],
      ),
    );
  }
}

class _DualThemePreview extends StatelessWidget {
  const _DualThemePreview({required this.builder});

  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final sideBySide = constraints.maxWidth >= 640;
        final light = _ThemedPreview(
          theme: PaediaTheme.lightTheme,
          label: 'Light',
          builder: builder,
        );
        final dark = _ThemedPreview(
          theme: PaediaTheme.darkTheme,
          label: 'Dark',
          builder: builder,
        );

        if (sideBySide) {
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: light),
                const VerticalDivider(width: 1),
                Expanded(child: dark),
              ],
            ),
          );
        }

        return Column(
          children: [
            light,
            const Divider(height: 24),
            dark,
          ],
        );
      },
    );
  }
}

class _ThemedPreview extends StatelessWidget {
  const _ThemedPreview({
    required this.theme,
    required this.label,
    required this.builder,
  });

  final ThemeData theme;
  final String label;
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: theme,
      child: Material(
        color: theme.colorScheme.surface,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 8),
              builder(context),
            ],
          ),
        ),
      ),
    );
  }
}

class _SurfacesTypographyPreview extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Swatch(
          label: 'surface',
          color: colorScheme.surface,
          onColor: colorScheme.onSurface,
        ),
        const SizedBox(height: 8),
        _Swatch(
          label: 'surfaceContainer',
          color: colorScheme.surfaceContainer,
          onColor: colorScheme.onSurface,
        ),
        const SizedBox(height: 12),
        Text('Display', style: theme.textTheme.displaySmall),
        Text('Headline', style: theme.textTheme.headlineSmall),
        Text('Title', style: theme.textTheme.titleLarge),
        Text('Body', style: theme.textTheme.bodyMedium),
        Text('Label', style: theme.textTheme.labelSmall),
      ],
    );
  }
}

class _ButtonsPreview extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        FilledButton(onPressed: () {}, child: const Text('Filled')),
        OutlinedButton(onPressed: () {}, child: const Text('Outlined')),
        TextButton(onPressed: () {}, child: const Text('Text')),
      ],
    );
  }
}

class _InputsPreview extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const TextField(
          decoration: InputDecoration(
            labelText: 'Label',
            hintText: 'Hint text',
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          decoration: const InputDecoration(
            labelText: 'With value',
          ),
          initialValue: 'Sample input',
        ),
      ],
    );
  }
}

class _CardsChipsPreview extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              'Card content',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: const [
            Chip(label: Text('Default')),
            Chip(
              avatar: Icon(Icons.star, size: 16),
              label: Text('With icon'),
            ),
          ],
        ),
      ],
    );
  }
}

class _ListTilesPreview extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.settings_outlined),
          title: const Text('Settings row'),
          subtitle: const Text('Secondary line'),
          trailing: const Icon(Icons.chevron_right),
        ),
        const Divider(),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Toggle row'),
          value: true,
          onChanged: (_) {},
        ),
      ],
    );
  }
}

class _ProgrammeTokensPreview extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final tokens = context.paediaTokens;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _TokenChip(label: 'Fasting', color: tokens.fastingDay),
        _TokenChip(label: 'Sabbath', color: tokens.sabbathDay),
        _TokenChip(label: 'Complete', color: tokens.programmeComplete),
        _TokenChip(label: 'Offline', color: tokens.offline),
      ],
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.label,
    required this.color,
    required this.onColor,
  });

  final String label;
  final Color color;
  final Color onColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Theme.of(context).dividerColor,
        ),
      ),
      child: Text(label, style: TextStyle(color: onColor, fontSize: 13)),
    );
  }
}

class _TokenChip extends StatelessWidget {
  const _TokenChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text(label),
      backgroundColor: color.withValues(alpha: 0.15),
      side: BorderSide(color: color.withValues(alpha: 0.5)),
      labelStyle: TextStyle(color: color),
    );
  }
}
