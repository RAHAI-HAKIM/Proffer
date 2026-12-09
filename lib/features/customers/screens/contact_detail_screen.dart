import 'package:material_ui/material_ui.dart';

import '../../../l10n/l10n.dart';

class ContactDetailScreen extends StatelessWidget {
  const ContactDetailScreen({super.key, required this.contactId});

  final String contactId;

  @override
  Widget build(BuildContext context) =>
      Center(key: ValueKey(contactId), child: Text(context.l10n.comingSoon));
}
