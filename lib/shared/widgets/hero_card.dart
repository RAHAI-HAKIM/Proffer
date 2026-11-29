import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';

/// The dark green card. Plain text and icons inside it are drawn in `onHero`.
/// `textTheme` styles carry their own colour, so give them
/// `.copyWith(color: context.colors.onHero)` or `onHeroMuted`.
class HeroCard extends StatelessWidget {
  const HeroCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final radius = BorderRadius.circular(AppRadius.hero);
    final isLight = Theme.of(context).brightness == Brightness.light;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          if (isLight)
            BoxShadow(
              color: colors.hero.withValues(alpha: 0.25),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
        ],
      ),
      child: Material(
        color: colors.hero,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: IconTheme.merge(
            data: IconThemeData(color: colors.onHero),
            child: DefaultTextStyle.merge(
              style: TextStyle(color: colors.onHero),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
