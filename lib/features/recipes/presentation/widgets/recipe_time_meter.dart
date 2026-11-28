import 'package:flutter/material.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/generated/l10n.dart';

/// EatPoint: how long a recipe takes, as a three-step gauge (quick, medium,
/// long) with the minutes of preparing, cooking and any resting time.
class RecipeTimeMeter extends StatelessWidget {
  final int? prepMinutes;
  final int? cookMinutes;
  final int restMinutes;

  /// One line, for list cards: the clock, the minutes and the gauge.
  final bool compact;

  const RecipeTimeMeter({
    super.key,
    this.prepMinutes,
    this.cookMinutes,
    this.restMinutes = 0,
    this.compact = false,
  });

  /// Up to this many minutes of work a recipe counts as quick.
  static const quickMinutes = 15;

  /// Up to this many, as medium; longer is long.
  static const mediumMinutes = 30;

  int get total => (prepMinutes ?? 0) + (cookMinutes ?? 0);

  /// 1 quick, 2 medium, 3 long.
  int get level => total <= quickMinutes
      ? 1
      : total <= mediumMinutes
      ? 2
      : 3;

  /// "45 min", "1 h 10 min", "8 h".
  static String format(BuildContext context, int minutes) {
    final s = S.of(context);
    if (minutes < 60) return '$minutes ${s.recipeMinutesShort}';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return m == 0
        ? '$h ${s.recipeHoursShort}'
        : '$h ${s.recipeHoursShort} $m ${s.recipeMinutesShort}';
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colour = switch (level) {
      1 => Colors.green.shade600,
      2 => Colors.orange.shade700,
      _ => Colors.red.shade600,
    };
    final levelName = switch (level) {
      1 => s.recipeTimeQuick,
      2 => s.recipeTimeMedium,
      _ => s.recipeTimeLong,
    };
    final gauge = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 3; i++)
          Container(
            width: compact ? 10 : 18,
            height: compact ? 6 : 8,
            margin: const EdgeInsets.only(right: 3),
            decoration: BoxDecoration(
              color: i <= level ? colour : scheme.outlineVariant,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
      ],
    );
    final headline = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.timer_outlined, size: compact ? 16 : 20, color: colour),
        const SizedBox(width: 4),
        Text(
          format(context, total),
          style:
              (compact ? theme.textTheme.bodySmall : theme.textTheme.titleSmall)
                  ?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(width: Dimens.spacing8),
        gauge,
        if (!compact) ...[
          const SizedBox(width: 4),
          Text(
            levelName,
            style: theme.textTheme.bodySmall?.copyWith(color: colour),
          ),
        ],
      ],
    );
    if (compact) {
      return Semantics(
        label: '${format(context, total)}, $levelName',
        child: headline,
      );
    }
    final parts = [
      if (prepMinutes != null && prepMinutes! > 0)
        s.recipePrepTime(format(context, prepMinutes!)),
      if (cookMinutes != null && cookMinutes! > 0)
        s.recipeCookTime(format(context, cookMinutes!)),
      if (restMinutes > 0) s.recipeRestTime(format(context, restMinutes)),
    ];
    return Semantics(
      identifier: 'recipe-time-meter',
      container: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          headline,
          if (parts.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              parts.join(' · '),
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// EatPoint: a recipe's method, as numbered steps.
class RecipeStepsList extends StatelessWidget {
  final List<String> steps;

  const RecipeStepsList({super.key, required this.steps});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < steps.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: Dimens.spacing12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 13,
                  backgroundColor: scheme.primaryContainer,
                  child: Text(
                    '${i + 1}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: Dimens.spacing12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(steps[i], style: theme.textTheme.bodyMedium),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
