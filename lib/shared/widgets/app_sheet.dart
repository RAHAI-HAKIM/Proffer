import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../core/icons.dart';
import 'buttons.dart';

/// Shows a bottom sheet with a drag handle, a title, a close button and a
/// scrolling body. It opens inside the current tab, so the header and the
/// bottom bar stay visible, and it stays above the keyboard.
///
/// The [builder] must not scroll or expand by itself. Close the sheet, with an
/// optional result, using `Navigator.of(context).pop(result)` from a context
/// below the builder.
Future<R?> showAppSheet<R>(
  BuildContext context, {
  required String title,
  required String subtitle,
  required WidgetBuilder builder,
}) {
  final colors = context.colors;
  final isLight = Theme.of(context).brightness == Brightness.light;

  return showModalBottomSheet<R>(
    context: context,
    useRootNavigator: false,
    isScrollControlled: true,
    backgroundColor: colors.sheet,
    barrierColor: Colors.black.withValues(alpha: isLight ? 0.4 : 0.65),
    clipBehavior: Clip.antiAlias,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.hero)),
    ),
    builder: (_) =>
        _AppSheet(title: title, subtitle: subtitle, builder: builder),
  );
}

class _AppSheet extends StatelessWidget {
  const _AppSheet({
    required this.title,
    required this.subtitle,
    required this.builder,
  });

  final String title;
  final String subtitle;
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, constraints) => ConstrainedBox(
        // Leaves a strip of the page visible above a tall sheet.
        constraints: BoxConstraints(maxHeight: constraints.maxHeight - 8),
        child: Padding(
          // Zero inside the app shell, which already makes room for the
          // keyboard.
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(top: 8, bottom: 8),
                  decoration: BoxDecoration(
                    color: context.colors.textMuted.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.pagePadding,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: textTheme.titleLarge),
                          Text(subtitle, style: textTheme.bodySmall),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    IconSquareButton(
                      icon: AppIcons.close,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSizes.pagePadding),
                  child: Builder(builder: builder),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
