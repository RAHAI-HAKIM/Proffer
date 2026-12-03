import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/widgets.dart';

/// The colours of a tile's icon square.
enum GlanceTone { purple, blue, neutral, lime }

/// One "At a glance" tile: icon, count, label and a footer line.
class GlanceTile extends StatelessWidget {
  const GlanceTile({
    super.key,
    required this.icon,
    required this.tone,
    required this.count,
    required this.label,
    required this.footer,
    required this.onTap,
    this.footerIsAlert = false,
  });

  final String icon;
  final GlanceTone tone;
  final int count;
  final String label, footer;
  final VoidCallback onTap;

  /// Shows the footer in bold danger colour, e.g. "1 overdue".
  final bool footerIsAlert;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final (background, foreground) = switch (tone) {
      GlanceTone.purple => (colors.purpleBg, colors.purple),
      GlanceTone.blue => (colors.blueBg, colors.blue),
      GlanceTone.neutral => (colors.surfaceSoft, colors.text),
      GlanceTone.lime => (colors.accent, colors.onAccent),
    };

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: BorderRadius.circular(AppRadius.button),
                ),
                child: AppIcon(icon, size: 22, color: foreground),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$count', style: textTheme.titleLarge),
                    // Shrinks a little on a 360 dp phone instead of cutting
                    // "Active leads" to "Active lea…".
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        label,
                        maxLines: 1,
                        style: textTheme.bodyMedium?.copyWith(
                          color: colors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(),
          ),
          Text(
            footer,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: footerIsAlert
                ? textTheme.labelLarge?.copyWith(color: colors.danger)
                : textTheme.bodyMedium?.copyWith(color: colors.textMuted),
          ),
        ],
      ),
    );
  }
}
