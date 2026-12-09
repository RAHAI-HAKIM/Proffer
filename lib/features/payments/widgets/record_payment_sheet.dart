import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock.dart';
import '../../../core/ids.dart';
import '../../../core/money.dart';
import '../../../domain/calculations.dart';
import '../../../domain/models.dart';
import '../../../domain/repository.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/widgets.dart';

/// Placeholder: Agent C replaces the contents and keeps the signature.
/// [projectId] preselects the project to pay.
Future<void> showRecordPaymentSheet(
  BuildContext context, {
  String? projectId,
}) => showAppSheet<void>(
  context,
  title: context.l10n.paymentsRecord,
  subtitle: context.l10n.paymentsSheetSubtitle,
  builder: (_) => _RecordPaymentSheet(projectId: projectId),
);

class _RecordPaymentSheet extends StatefulWidget {
  const _RecordPaymentSheet({this.projectId});

  final String? projectId;

  @override
  State<_RecordPaymentSheet> createState() => _RecordPaymentSheetState();
}

class _RecordPaymentSheetState extends State<_RecordPaymentSheet> {
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  List<Invoice> _openInvoices = const [];
  Invoice? _invoice;
  DateTime _date = AppClock.today;
  PaymentMethod _method = PaymentMethod.bankTransfer;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final projectRepository = context.read<Repository<Project>>();
    final contactRepository = context.read<Repository<Contact>>();
    final paymentRepository = context.read<Repository<Payment>>();
    final projects = await projectRepository.getAll();
    final contacts = await contactRepository.getAll();
    final payments = await paymentRepository.getAll();
    if (!mounted) return;
    final open = buildInvoices(
      projects,
      contacts,
      payments,
    ).where((invoice) => invoice.remainingCents > 0).toList();
    Invoice? selected;
    if (widget.projectId != null) {
      for (final invoice in open) {
        if (invoice.project.id == widget.projectId) {
          selected = invoice;
          break;
        }
      }
    }
    selected ??= open.isEmpty ? null : open.first;
    setState(() {
      _openInvoices = open;
      _invoice = selected;
      _loaded = true;
    });
  }

  List<Contact> get _contacts => [
    for (final invoice in _openInvoices)
      if (!_openInvoices
          .take(_openInvoices.indexOf(invoice))
          .any((item) => item.contact.id == invoice.contact.id))
        invoice.contact,
  ];

  List<Invoice> get _projectsForContact {
    final contactId = _invoice?.contact.id;
    if (contactId == null) return const [];
    return _openInvoices
        .where((invoice) => invoice.contact.id == contactId)
        .toList();
  }

  int? get _amountCents => parseCents(_amountController.text);

  String? _localizedValidation(BuildContext context) {
    if (_invoice == null) return context.l10n.paymentsChooseProject;
    final amountCents = _amountCents;
    if (amountCents == null || amountCents <= 0) {
      return context.l10n.paymentsAmountPositive;
    }
    if (validatePayment(amountCents, _invoice!.remainingCents) != null) {
      return context.l10n.paymentsAmountTooLarge;
    }
    return null;
  }

  Future<void> _save() async {
    final invoice = _invoice;
    final amountCents = _amountCents;
    if (invoice == null ||
        amountCents == null ||
        validatePayment(amountCents, invoice.remainingCents) != null) {
      setState(() {});
      return;
    }
    // Saves through the repository: the sheet opens in its own route, outside
    // the Payments screen, so it cannot read that screen's cubit. The Payments
    // screen and the Overview refresh from the repository's change stream.
    final note = _noteController.text.trim();
    await context.read<Repository<Payment>>().save(
      Payment(
        id: newId(),
        projectId: invoice.project.id,
        amountCents: amountCents,
        date: _date,
        method: _method,
        note: note.isEmpty ? null : note,
      ),
    );
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: EmptyState(message: context.l10n.paymentsLoadingProjects),
      );
    }
    if (_openInvoices.isEmpty) {
      return EmptyState(message: context.l10n.paymentsNoOpenInvoices);
    }

    final invoice = _invoice!;
    final amountCents = _amountCents;
    final validation = _localizedValidation(context);
    final buttonAmount = amountCents == null || amountCents <= 0
        ? ''
        : formatMoney(amountCents);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SelectField<Contact>(
          label: context.l10n.quotesClient,
          value: invoice.contact,
          options: _contacts,
          display: (contact) => contact.displayCompany,
          onChanged: (contact) {
            final project = _openInvoices.firstWhere(
              (item) => item.contact.id == contact.id,
            );
            setState(() {
              _invoice = project;
              _amountController.clear();
            });
          },
        ),
        const SizedBox(height: 12),
        SelectField<Invoice>(
          label: context.l10n.paymentsProject,
          value: _projectsForContact.contains(invoice) ? invoice : null,
          options: _projectsForContact,
          display: (item) => item.project.title,
          onChanged: (item) {
            setState(() {
              _invoice = item;
              _amountController.clear();
            });
          },
        ),
        const SizedBox(height: 12),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: SummaryRow(
            label: context.l10n.paymentsOutstandingBalance,
            value: formatMoney(invoice.remainingCents),
          ),
        ),
        const SizedBox(height: 12),
        LabeledField(
          label: context.l10n.paymentsAmountReceived,
          controller: _amountController,
          hint: '625.00',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (_) => setState(() {}),
        ),
        if (validation != null && _amountController.text.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            validation,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: context.colors.danger),
          ),
        ],
        const SizedBox(height: 12),
        DateField(
          label: context.l10n.paymentsPaymentDate,
          value: _date,
          onChanged: (date) => setState(() => _date = date),
        ),
        const SizedBox(height: 12),
        SelectField<PaymentMethod>(
          label: context.l10n.paymentsMethod,
          value: _method,
          options: PaymentMethod.values,
          display: (method) => switch (method) {
            PaymentMethod.bankTransfer =>
              context.l10n.paymentsMethodBankTransfer,
            PaymentMethod.cash => context.l10n.paymentsMethodCash,
            PaymentMethod.card => context.l10n.paymentsMethodCard,
            PaymentMethod.other => context.l10n.paymentsMethodOther,
          },
          onChanged: (method) => setState(() => _method = method),
        ),
        const SizedBox(height: 12),
        LabeledField(
          label: context.l10n.paymentsNote,
          controller: _noteController,
          hint: context.l10n.paymentsOptional,
          maxLines: 3,
        ),
        const SizedBox(height: 16),
        AccentButton(
          label: buttonAmount.isEmpty
              ? context.l10n.paymentsRecordAction
              : context.l10n.paymentsRecordAmount(buttonAmount),
          onPressed: validation == null ? _save : null,
        ),
      ],
    );
  }
}
