import 'package:material_ui/material_ui.dart';

import '../../../domain/models.dart';
import '../../../shared/widgets/widgets.dart';

/// Placeholder: Agent B replaces the contents and keeps the signature.
Future<void> showAddContactSheet(
  BuildContext context, {
  ContactType initialType = ContactType.lead,
}) => showAppSheet<void>(
  context,
  title: initialType == ContactType.lead ? 'Add a lead' : 'Add a client',
  subtitle: 'Capture the relationship in one place',
  builder: (_) => const EmptyState(message: 'This form is built in task B2.'),
);
