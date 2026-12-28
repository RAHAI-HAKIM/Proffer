import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/remote/intake_link_service.dart';
import '../../../data/remote/sync_service.dart';
import '../../../domain/models.dart';
import '../../../domain/repository.dart';
import '../../../features/auth/cubit/auth_cubit.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/widgets.dart';

class IncomingLeadsScreen extends StatefulWidget {
  const IncomingLeadsScreen({super.key});

  @override
  State<IncomingLeadsScreen> createState() => _IncomingLeadsScreenState();
}

class _IncomingLeadsScreenState extends State<IncomingLeadsScreen> {
  Uri? _shareLink;
  List<Contact> _leads = const [];
  bool _loadingLink = true;
  bool _loadingLeads = true;
  bool _linkActionInProgress = false;
  String? _linkError;
  String? _leadsError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_loadShareLink());
      unawaited(_loadLeads());
    });
  }

  String? get _uid => context.read<AuthCubit>().state.user?.uid;

  Future<void> _loadShareLink({bool replace = false}) async {
    final uid = _uid;
    if (uid == null) {
      setState(() {
        _loadingLink = false;
        _linkError = context.l10n.intakeLinkError;
      });
      return;
    }
    setState(() {
      _loadingLink = true;
      _linkError = null;
    });
    try {
      final service = context.read<IntakeLinkService>();
      final link = replace
          ? await service.createShareLink(uid)
          : await service.getOrCreateShareLink(uid);
      if (!mounted) return;
      setState(() {
        _shareLink = link;
        _loadingLink = false;
        _linkActionInProgress = false;
      });
    } on Object catch (error, stackTrace) {
      debugPrint('Failed to load the intake link: $error\n$stackTrace');
      if (!mounted) return;
      setState(() {
        _loadingLink = false;
        _linkActionInProgress = false;
        _linkError = context.l10n.intakeLinkError;
      });
    }
  }

  Future<void> _loadLeads() async {
    final sync = context.read<SyncService>();
    final contactsRepository = context.read<Repository<Contact>>();
    final leadsError = context.l10n.intakeLeadsError;
    setState(() {
      _loadingLeads = true;
      _leadsError = null;
    });
    try {
      await sync.syncNow();
      final contacts = await contactsRepository.getAll();
      final leads =
          contacts.where((contact) => contact.type == ContactType.lead).toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      if (!mounted) return;
      setState(() {
        _leads = leads;
        _loadingLeads = false;
      });
    } on Object catch (error, stackTrace) {
      debugPrint('Failed to load incoming leads: $error\n$stackTrace');
      if (!mounted) return;
      setState(() {
        _loadingLeads = false;
        _leadsError = leadsError;
      });
    }
  }

  Future<void> _copyShareLink() async {
    final link = _shareLink;
    if (link == null) return;
    try {
      await Clipboard.setData(ClipboardData(text: link.toString()));
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l10n.intakeLinkCopied)));
    } on Object catch (error, stackTrace) {
      debugPrint('Failed to copy the intake link: $error\n$stackTrace');
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.intakeLinkCopyError)));
    }
  }

  Future<void> _revokeShareLink() async {
    final uid = _uid;
    if (uid == null || _linkActionInProgress) return;
    final confirmed = await _confirmLinkAction(
      title: context.l10n.intakeRevokeConfirmTitle,
      message: context.l10n.intakeRevokeConfirmBody,
      action: context.l10n.intakeRevokeLink,
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _linkActionInProgress = true;
      _linkError = null;
    });
    try {
      await context.read<IntakeLinkService>().revokeShareLink(uid);
      if (!mounted) return;
      setState(() {
        _shareLink = null;
        _linkActionInProgress = false;
      });
    } on Object catch (error, stackTrace) {
      debugPrint('Failed to revoke the intake link: $error\n$stackTrace');
      if (!mounted) return;
      setState(() {
        _linkActionInProgress = false;
        _linkError = context.l10n.intakeLinkError;
      });
    }
  }

  Future<void> _replaceShareLink() async {
    if (_linkActionInProgress) return;
    final confirmed = await _confirmLinkAction(
      title: context.l10n.intakeReplaceConfirmTitle,
      message: context.l10n.intakeReplaceConfirmBody,
      action: context.l10n.intakeReplaceLink,
    );
    if (confirmed != true || !mounted) return;
    setState(() => _linkActionInProgress = true);
    await _loadShareLink(replace: true);
  }

  Future<bool?> _confirmLinkAction({
    required String title,
    required String message,
    required String action,
  }) => showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(context.l10n.intakeCancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(action),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.all(AppSizes.pagePadding),
      children: [
        PageHeader(
          eyebrow: l10n.intakeEyebrow,
          title: l10n.intakeTitle,
          action: IconSquareButton(
            icon: AppIcons.back,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ),
        const SizedBox(height: 20),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.intakeShareTitle, style: textTheme.titleMedium),
              const SizedBox(height: 6),
              Text(
                l10n.intakeShareDescription,
                style: textTheme.bodyMedium?.copyWith(color: colors.textMuted),
              ),
              const SizedBox(height: 16),
              if (_loadingLink)
                const Center(child: CircularProgressIndicator())
              else if (_linkError != null) ...[
                Text(_linkError!, style: TextStyle(color: colors.dotOverdue)),
                const SizedBox(height: 10),
                SecondaryButton(
                  label: l10n.intakeRetry,
                  onPressed: _linkActionInProgress ? null : _loadShareLink,
                ),
              ] else if (_shareLink != null) ...[
                SelectableText(
                  _shareLink.toString(),
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    SecondaryButton(
                      label: l10n.intakeCopyLink,
                      onPressed: _linkActionInProgress ? null : _copyShareLink,
                    ),
                    SecondaryButton(
                      label: l10n.intakeReplaceLink,
                      onPressed: _linkActionInProgress
                          ? null
                          : _replaceShareLink,
                    ),
                    SecondaryButton(
                      label: l10n.intakeRevokeLink,
                      onPressed: _linkActionInProgress
                          ? null
                          : _revokeShareLink,
                    ),
                  ],
                ),
                if (_linkActionInProgress) ...[
                  const SizedBox(height: 12),
                  const LinearProgressIndicator(),
                ],
              ] else
                PrimaryButton(
                  label: l10n.intakeCreateLink,
                  onPressed: _linkActionInProgress
                      ? null
                      : () => _loadShareLink(replace: true),
                ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: Text(l10n.intakeLeadsTitle, style: textTheme.titleLarge),
            ),
            SecondaryButton(
              label: l10n.intakeRefreshLeads,
              onPressed: _loadingLeads ? null : _loadLeads,
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_loadingLeads)
          const Center(child: CircularProgressIndicator())
        else if (_leadsError != null)
          AppCard(child: Text(_leadsError!))
        else if (_leads.isEmpty)
          AppCard(child: Text(l10n.intakeLeadsEmpty))
        else
          for (final lead in _leads) ...[
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(lead.name, style: textTheme.titleMedium),
                  if (lead.company != null) ...[
                    const SizedBox(height: 4),
                    Text(lead.company!, style: textTheme.bodyMedium),
                  ],
                  if (lead.service != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      lead.service!,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.textMuted,
                      ),
                    ),
                  ],
                  if (lead.email != null) ...[
                    const SizedBox(height: 8),
                    Text(lead.email!, style: textTheme.bodySmall),
                  ],
                  if (lead.phone != null) ...[
                    const SizedBox(height: 4),
                    Text(lead.phone!, style: textTheme.bodySmall),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}
