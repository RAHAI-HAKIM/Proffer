import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/widgets.dart';

/// Placeholder: Agent C replaces the contents and keeps the signature.
/// [projectId] preselects the project to pay.
Future<void> showRecordPaymentSheet(
  BuildContext context, {
  String? projectId,
}) => showAppSheet<void>(
  context,
  title: 'Record a payment',
  subtitle: 'Apply payment to a customer project',
  builder: (_) => const EmptyState(message: 'This form is built in task C2.'),
);
