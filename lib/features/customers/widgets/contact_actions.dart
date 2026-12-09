import 'package:material_ui/material_ui.dart';

import '../../../domain/models.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/widgets.dart';
import '../contact_links.dart';

/// Call, Email and WhatsApp. A button is disabled when its field is empty.
class ContactActions extends StatelessWidget {
  const ContactActions({
    super.key,
    required this.contact,
    this.openLink = openExternalLink,
  });

  final Contact contact;
  final LinkOpener openLink;

  Future<void> _open(BuildContext context, Uri uri) async {
    final messenger = ScaffoldMessenger.of(context);
    final message = context.l10n.customersCannotOpen;
    if (await openLink(uri)) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // TODO(shared): AppIcons has no mail or chat icon yet, so the three
    // buttons are labels only.
    final actions = [
      (l10n.customersCall, callUri(contact.phone)),
      (
        l10n.customersEmailAction,
        emailUri(contact.email, service: contact.service),
      ),
      (l10n.customersWhatsApp, whatsAppUri(contact.phone)),
    ];
    return Row(
      children: [
        for (final (i, (label, uri)) in actions.indexed) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: SecondaryButton(
              label: label,
              onPressed: uri == null ? null : () => _open(context, uri),
            ),
          ),
        ],
      ],
    );
  }
}
