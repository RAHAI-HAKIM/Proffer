import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_routes.dart';
import '../../../domain/models.dart';
import '../../../domain/repository.dart';
import '../../../shared/widgets/widgets.dart';

/// Placeholder: Agent C replaces the contents and keeps the name.
class QuoteEditorScreen extends StatelessWidget {
  const QuoteEditorScreen({super.key});

  /// Opens the preview of the first seeded quote, to exercise the route.
  Future<void> _preview(BuildContext context) async {
    final quotes = await context.read<Repository<Quote>>().getAll();
    if (!context.mounted || quotes.isEmpty) return;
    await Navigator.of(context)
        .pushNamed(AppRoutes.quotePreview, arguments: quotes.first);
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(AppSizes.pagePadding),
    children: [
      PageHeader(
        eyebrow: 'QuickQuote',
        title: 'New quotation',
        action: SecondaryButton(
          label: 'Save draft',
          onPressed: () => showComingSoon(context),
        ),
      ),
      const EmptyState(message: 'The quotation editor is built in task C1.'),
      PrimaryButton(label: 'Preview quote', onPressed: () => _preview(context)),
    ],
  );
}
