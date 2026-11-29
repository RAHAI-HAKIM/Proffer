import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';

/// The bar above every tab: the wordmark (text only) and the tagline.
/// It covers the status bar area.
class ProfferHeader extends StatelessWidget {
  const ProfferHeader({super.key});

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
          padding: const EdgeInsets.symmetric(
            horizontal: AppSizes.pagePadding,
            vertical: 10,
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
                  'Freelance, organized.',
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
