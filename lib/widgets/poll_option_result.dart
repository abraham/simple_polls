import 'package:material_ui/material_ui.dart';

import '../locale/poll_locale.dart';
import '../style/poll_style.dart';
import '../style/poll_style_defaults.dart';
import 'poll_expressive.dart';
import 'poll_progress_bar.dart';

/// One option's label, share of the votes, and bar in the results view.
class PollOptionResult extends StatelessWidget {
  final String label;

  /// The share from 0 to 1, or null if unknown, which hides the bar and number.
  final double? percentage;
  final bool isSelected;

  /// True for the option(s) with the most votes (Expressive only).
  final bool isLeading;
  final PollStyle style;
  final PollLocale locale;

  /// See [PollProgressBar.growIn].
  final bool growIn;
  const PollOptionResult({
    super.key,
    required this.label,
    required this.percentage,
    this.isSelected = false,
    this.isLeading = false,
    this.style = const PollStyle(),
    this.locale = PollLocale.en,
    this.growIn = false,
  });

  static final RoundedPolygon selectedBadgeShape = MaterialShapes.cookie12Sided;
  static final RoundedPolygon leadingBadgeShape = MaterialShapes.softBurst;

  @override
  Widget build(BuildContext context) {
    // Screen readers announce the label, badges, and percentage as one item.
    return MergeSemantics(
      child: style.isExpressive
          ? _buildExpressive(context)
          : _buildMaterial3(context),
    );
  }

  Widget _buildExpressive(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final percentage = this.percentage;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      label,
                      style:
                          style.optionTextStyle ??
                          textTheme.titleSmall?.copyWith(
                            color: colors.onSurface,
                            fontWeight: isSelected ? FontWeight.w700 : null,
                          ),
                    ),
                  ),
                  if (isSelected) ...[
                    const SizedBox(width: 8),
                    PollShapeBadge(
                      shape: selectedBadgeShape,
                      color: colors.primary,
                      icon: Icons.check,
                      iconColor: colors.onPrimary,
                      semanticLabel: locale.selectedLabel,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (isLeading) ...[
              PollShapeBadge(
                shape: leadingBadgeShape,
                color: colors.tertiaryContainer,
                icon: Icons.star_rounded,
                iconColor: colors.onTertiaryContainer,
                semanticLabel: locale.leadingLabel,
              ),
              const SizedBox(width: 6),
            ],
            if (percentage != null)
              Text(
                locale.formatPercentage(percentage),
                style: textTheme.labelLarge?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
          ],
        ),
        if (percentage != null) ...[
          const SizedBox(height: 6),
          PollProgressBar(value: percentage, style: style, growIn: growIn),
        ],
      ],
    );
  }

  Widget _buildMaterial3(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final labelLarge = Theme.of(context).textTheme.labelLarge;
    final percentage = this.percentage;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      minVerticalPadding: 0,
      visualDensity: VisualDensity.compact,
      title: Stack(
        children: [
          // Stretches to the label so wrapped lines stay on the bar.
          if (percentage != null)
            Positioned.fill(
              child: PollProgressBar(value: percentage, style: style),
            ),
          ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: style.effectiveProgressBarHeight,
            ),
            child: Row(
              children: [
                Flexible(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: 10,
                      top: 6,
                      bottom: 6,
                    ),
                    child: Text(
                      label,
                      style:
                          style.optionTextStyle ??
                          labelLarge?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                ),
                if (isSelected)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 10),
                    child: Icon(
                      Icons.check_circle,
                      color: colors.primary,
                      size: 18,
                      semanticLabel: locale.selectedLabel,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      trailing: percentage == null
          ? null
          : Text(
              locale.formatPercentage(percentage),
              overflow: TextOverflow.ellipsis,
              style: labelLarge?.copyWith(color: colors.onSurfaceVariant),
            ),
    );
  }
}
