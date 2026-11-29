import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';
import '../features/follow_ups/screens/follow_ups_screen.dart';
import '../features/quotes/screens/quote_preview_screen.dart';
import 'theme/app_theme.dart';

/// Screens pushed inside the current tab, with
/// `Navigator.of(context).pushNamed(...)`.
abstract final class AppRoutes {
  static const followUps = '/follow-ups';

  /// Needs a [Quote] as the argument.
  static const quotePreview = '/quote-preview';

  /// The route factory of a tab's navigator, whose first screen is [root].
  static Route<void> onGenerateRoute(
    RouteSettings settings, {
    required Widget root,
  }) {
    final page = switch (settings.name) {
      Navigator.defaultRouteName => root,
      followUps => const FollowUpsScreen(),
      quotePreview => QuotePreviewScreen(quote: settings.arguments! as Quote),
      _ => throw ArgumentError('Unknown route: ${settings.name}'),
    };
    return MaterialPageRoute<void>(
      settings: settings,
      // Gives every screen an opaque background, so it needs no Scaffold.
      builder: (context) =>
          Material(color: context.colors.background, child: page),
    );
  }
}
