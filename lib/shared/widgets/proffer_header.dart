import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../core/icons.dart';
import '../../l10n/l10n.dart';

/// The bar above every tab: the wordmark (text only), the tagline and, when
/// [onSettings] is given, a settings button. It covers the status bar area.
class ProfferHeader extends StatelessWidget {
  const ProfferHeader({super.key, this.onSettings});

  final VoidCallback? onSettings;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.header,
        border: Border(bottom: BorderSide(color: colors.border)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          // The button is as tall as the tap target, so the bar keeps its
          // height with less padding around it.
          padding: EdgeInsets.only(
            left: AppSizes.pagePadding,
            right: onSettings == null ? AppSizes.pagePadding : 4,
            top: onSettings == null ? 10 : 2,
            bottom: onSettings == null ? 10 : 2,
          ),
          child: Row(
            children: [
              Text(
                'Proffer',
                style: TextStyle(
                  fontFamily: AppFonts.wordmark,
                  fontWeight: FontWeight.w600,
                  fontSize: 26,
                  height: 1.2,
                  color: colors.text,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  context.l10n.headerTagline,
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              if (onSettings != null)
                Semantics(
                  button: true,
                  label: context.l10n.settingsButtonLabel,
                  // Draws the ripple above the header's own background.
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkResponse(
                      onTap: onSettings,
                      radius: 24,
                      child: SizedBox.square(
                        dimension: AppSizes.minTapTarget,
                        child: Center(
                          child: AppIcon(
                            AppIcons.settings,
                            size: 22,
                            color: colors.textMuted,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
