import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../core/icons.dart';

/// The main action: dark green in light mode, lime in dark mode.
/// Pass `expand: false` when it sits inside a `Row`.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.expand = true,
  });

  final String label;

  /// One of the [AppIcons] constants, drawn before the label.
  final String? icon;

  /// Null disables the button.
  final VoidCallback? onPressed;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final button = FilledButton(
      onPressed: onPressed,
      style: _filledStyle(colors.primary, colors.onPrimary),
      child: _ButtonLabel(label: label, icon: icon),
    );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

/// The lime action in both themes, such as "Add item".
class AccentButton extends StatelessWidget {
  const AccentButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
  });

  final String label;
  final String? icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return FilledButton(
      onPressed: onPressed,
      style: _filledStyle(colors.accent, colors.onAccent),
      child: _ButtonLabel(label: label, icon: icon),
    );
  }
}

/// A bordered button that is only as wide as its content.
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
  });

  final String label;
  final String? icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: colors.surface,
        foregroundColor: colors.text,
        side: BorderSide(color: colors.border),
        minimumSize: const Size.square(AppSizes.minTapTarget),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        shape: _buttonShape,
        textStyle: Theme.of(context).textTheme.labelMedium,
      ),
      child: _ButtonLabel(label: label, icon: icon),
    );
  }
}

/// A square icon button, with an optional red dot when [badge] is true.
class IconSquareButton extends StatelessWidget {
  const IconSquareButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.badge = false,
  });

  final String icon;
  final VoidCallback? onPressed;
  final bool badge;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      enabled: onPressed != null,
      // Read out by screen readers, e.g. "close" or "arrow left".
      label: icon.replaceAll('-', ' '),
      child: Material(
        color: colors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.button),
          side: BorderSide(color: colors.border),
        ),
        child: InkWell(
          onTap: onPressed,
          child: SizedBox.square(
            dimension: AppSizes.minTapTarget,
            child: Stack(
              alignment: Alignment.center,
              children: [
                AppIcon(
                  icon,
                  size: 22,
                  color: onPressed == null ? colors.textMuted : colors.text,
                ),
                if (badge)
                  Positioned(
                    top: 11,
                    right: 12,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: colors.dotOverdue,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

final _buttonShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.circular(AppRadius.button),
);

ButtonStyle _filledStyle(Color background, Color foreground) =>
    FilledButton.styleFrom(
      backgroundColor: background,
      foregroundColor: foreground,
      disabledBackgroundColor: background.withValues(alpha: 0.4),
      disabledForegroundColor: foreground.withValues(alpha: 0.7),
      minimumSize: const Size.square(AppSizes.minTapTarget),
      padding: const EdgeInsets.symmetric(horizontal: 18),
      shape: _buttonShape,
    );

class _ButtonLabel extends StatelessWidget {
  const _ButtonLabel({required this.label, this.icon});

  final String label;
  final String? icon;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (icon != null) ...[AppIcon(icon!, size: 18), const SizedBox(width: 8)],
      Flexible(
        child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    ],
  );
}
