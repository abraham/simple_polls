import 'package:material_ui/material_ui.dart';

import '../style/poll_style.dart';
import '../style/poll_style_defaults.dart';
import 'poll_expressive.dart';

class PollOptionButton extends StatelessWidget {
  final String label;

  /// Null disables the option.
  final VoidCallback? onPressed;
  final PollStyle style;

  /// Non-null makes the option toggleable with a selection indicator, as in
  /// multi-select polls where options are toggled before submitting.
  final bool? isSelected;

  /// Shows a loading indicator while this option's vote is submitting
  /// (Expressive only).
  final bool isLoading;
  const PollOptionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.style = const PollStyle(),
    this.isSelected,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return style.isExpressive
        ? _buildExpressive(context)
        : _buildMaterial3(context);
  }

  Widget _buildExpressive(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final selected = isSelected ?? false;
    final enabled = onPressed != null;
    final Widget? leading = isLoading
        ? const PollShapeLoader()
        : isSelected != null
        ? PollSelectionIndicator(
            selected: selected,
            color: !enabled
                ? _disabledColor(colors)
                : selected
                ? colors.onPrimary
                : colors.primary,
            checkColor: enabled ? colors.primary : colors.surface,
          )
        : null;
    return expressiveButtonTheme(
      context,
      child: ElevatedButton(
        onPressed: onPressed,
        isSelected: isSelected,
        style: ElevatedButton.styleFrom(
          sizeVariant: ButtonSizeVariant.medium,
          shape: style.effectiveOptionShape,
          textStyle: style.optionTextStyle,
        ).copyWith(elevation: style.buttonElevation),
        child: _labelRow([
          if (leading != null) ...[leading, const SizedBox(width: 12)],
        ]),
      ),
    );
  }

  /// Matches the foreground of a disabled Material 3 button.
  Color _disabledColor(ColorScheme colors) =>
      colors.onSurface.withValues(alpha: 0.38);

  /// Start-aligns [label] after [leading], wrapping long labels onto more
  /// lines; the vertical padding keeps wrapped lines off the button's edges.
  Widget _labelRow(List<Widget> leading) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          ...leading,
          Flexible(child: Text(label)),
        ],
      ),
    );
  }

  Widget _buildMaterial3(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final selected = isSelected ?? false;
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: colors.primary,
        backgroundColor: selected ? colors.primaryContainer : null,
        shape: style.effectiveOptionShape,
        side: BorderSide(
          color: onPressed == null
              ? colors.onSurface.withValues(alpha: 0.12)
              : colors.primary,
          width: 1.5,
        ),
        textStyle:
            style.optionTextStyle ?? Theme.of(context).textTheme.labelLarge,
      ),
      child: _labelRow([
        if (selected) ...[
          Icon(
            Icons.check_circle,
            size: 16,
            color: onPressed == null ? _disabledColor(colors) : colors.primary,
          ),
          const SizedBox(width: 6),
        ],
      ]),
    );
  }
}
