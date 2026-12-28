import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';
import '../features/customers/screens/contact_detail_screen.dart';
import '../features/follow_ups/screens/follow_ups_screen.dart';
import '../features/intake/screens/incoming_leads_screen.dart';
import '../features/payments/screens/invoice_screen.dart';
import '../features/projects/screens/project_detail_screen.dart';
import '../features/projects/screens/project_list_screen.dart';
import '../features/quotes/screens/quote_editor_screen.dart';
import '../features/quotes/screens/quote_preview_screen.dart';
import 'theme/app_theme.dart';

/// Screens pushed inside the current tab, with
/// `Navigator.of(context).pushNamed(...)`.
abstract final class AppRoutes {
  static const followUps = '/follow-ups';
  static const contactDetail = '/contact';
  static const quoteEditor = '/quote-editor';
  static const invoice = '/invoice';
  static const projects = '/projects';
  static const projectDetail = '/project';
  static const incomingLeads = '/incoming-leads';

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
      contactDetail => ContactDetailScreen(
        contactId: _requiredStringArgument(settings),
      ),
      quoteEditor => QuoteEditorScreen(quote: _optionalQuoteArgument(settings)),
      invoice => InvoiceScreen(projectId: _requiredStringArgument(settings)),
      projects => const ProjectListScreen(),
      incomingLeads => const IncomingLeadsScreen(),
      projectDetail => ProjectDetailScreen(
        projectId: _requiredStringArgument(settings),
      ),
      quotePreview => QuotePreviewScreen(
        quote: _requiredQuoteArgument(settings),
      ),
      _ => throw ArgumentError('Unknown route: ${settings.name}'),
    };
    return MaterialPageRoute<void>(
      settings: settings,
      // Gives every screen an opaque background, so it needs no Scaffold.
      builder: (context) =>
          Material(color: context.colors.background, child: page),
    );
  }

  static String _requiredStringArgument(RouteSettings settings) {
    final argument = settings.arguments;
    if (argument is String) return argument;
    throw ArgumentError.value(
      argument,
      'settings.arguments',
      'Expected a String for ${settings.name}',
    );
  }

  static Quote? _optionalQuoteArgument(RouteSettings settings) {
    final argument = settings.arguments;
    if (argument == null) return null;
    if (argument is Quote) return argument;
    throw ArgumentError.value(
      argument,
      'settings.arguments',
      'Expected a Quote or null for ${settings.name}',
    );
  }

  static Quote _requiredQuoteArgument(RouteSettings settings) {
    final argument = settings.arguments;
    if (argument is Quote) return argument;
    throw ArgumentError.value(
      argument,
      'settings.arguments',
      'Expected a Quote for ${settings.name}',
    );
  }
}
