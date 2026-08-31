import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:google_fonts/google_fonts.dart';

class CompletionRing extends HookWidget {
  final int completed;
  final int total;
  final double size;
  final double strokeWidth;

  const CompletionRing({
    super.key,
    required this.completed,
    required this.total,
    this.size = 110.0,
    this.strokeWidth = 9.0,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final targetProgress = total == 0 ? 0.0 : (completed / total).clamp(0.0, 1.0);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: targetProgress),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      builder: (context, progress, child) {
        final percentage = (progress * 100).round();

        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Background track
              SizedBox(
                width: size,
                height: size,
                child: CircularProgressIndicator(
                  value: 1.0,
                  strokeWidth: strokeWidth,
                  strokeCap: StrokeCap.round,
                  color: theme.colorScheme.surfaceContainerHigh,
                ),
              ),
              // Animated progress ring
              SizedBox(
                width: size,
                height: size,
                child: CircularProgressIndicator(
                  value: progress,
                  strokeWidth: strokeWidth,
                  strokeCap: StrokeCap.round,
                  color: percentage == 100 && total > 0
                      ? const Color(0xFF10B981) // Crisp success green when 100%
                      : theme.colorScheme.primary,
                ),
              ),
              // Percentage text in the center with tabular figures to avoid jitter
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$percentage%',
                    style: GoogleFonts.inter(
                      fontSize: size * 0.22,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                      letterSpacing: -0.5,
                      fontFeatures: const [
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                  Text(
                    '$completed of $total',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
