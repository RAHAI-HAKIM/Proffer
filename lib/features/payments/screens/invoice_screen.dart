import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n.dart';

class InvoiceScreen extends StatelessWidget {
  const InvoiceScreen({super.key, required this.projectId});

  final String projectId;

  @override
  Widget build(BuildContext context) =>
      Center(key: ValueKey(projectId), child: Text(context.l10n.comingSoon));
}
