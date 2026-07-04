import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:paedia/shared/layout/readable_content_width.dart';

/// Scripture typography tuned for memorization drills.
class ScriptureText extends StatelessWidget {
  const ScriptureText(
    this.text, {
    super.key,
    this.style,
    this.textAlign = TextAlign.left,
    this.semanticsLabel,
  });

  final String text;
  final TextStyle? style;
  final TextAlign textAlign;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base = GoogleFonts.literata(
      fontSize: 20,
      height: 1.55,
      letterSpacing: 0.15,
      color: theme.colorScheme.onSurface,
    );

    return Semantics(
      label: semanticsLabel ?? text,
      child: Text(
        text,
        textAlign: textAlign,
        style: base.merge(style),
      ),
    );
  }
}

/// Card wrapper with readable width for scripture drills.
class ScriptureDrillCard extends StatelessWidget {
  const ScriptureDrillCard({
    super.key,
    required this.verseReference,
    required this.child,
    this.footer,
  });

  final String verseReference;
  final Widget child;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ReadableContentWidth(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                verseReference,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              child,
              if (footer != null) ...[
                const SizedBox(height: 16),
                footer!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
