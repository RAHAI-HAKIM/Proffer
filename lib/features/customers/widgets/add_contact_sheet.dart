import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money.dart';
import '../../../domain/models.dart';
import '../../../domain/repository.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/widgets.dart';
import '../cubit/add_contact_cubit.dart';
import 'customer_labels.dart';

/// The "Add a lead" / "Add a client" sheet. Its title follows the
/// Lead / Client toggle. With [existing] it edits that contact instead.
Future<void> showAddContactSheet(
  BuildContext context, {
  ContactType initialType = ContactType.lead,
  Contact? existing,
}) {
  // TODO(shared): showAppSheet takes a fixed title, but this sheet's title
  // changes with the Lead / Client toggle, so the sheet frame is copied here.
  final colors = context.colors;
  final isLight = Theme.of(context).brightness == Brightness.light;
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: false,
    isScrollControlled: true,
    backgroundColor: colors.sheet,
    barrierColor: Colors.black.withValues(alpha: isLight ? 0.4 : 0.65),
    clipBehavior: Clip.antiAlias,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.hero)),
    ),
    builder: (context) => BlocProvider(
      create: (context) => AddContactCubit(
        contacts: context.read<Repository<Contact>>(),
        followUps: context.read<Repository<FollowUp>>(),
        projects: context.read<Repository<Project>>(),
      ),
      child: _AddContactSheet(
        initialType: existing?.type ?? initialType,
        existing: existing,
      ),
    ),
  );
}

class _AddContactSheet extends StatefulWidget {
  const _AddContactSheet({required this.initialType, this.existing});

  final ContactType initialType;

  /// The contact being edited, or null when adding one.
  final Contact? existing;

  @override
  State<_AddContactSheet> createState() => _AddContactSheetState();
}

class _AddContactSheetState extends State<_AddContactSheet> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _company = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _service = TextEditingController();
  final _price = TextEditingController();
  final _history = TextEditingController();

  late ContactType _type = widget.initialType;
  ProjectStatus _status = ProjectStatus.inProgress;

  /// The follow-up date of a lead, or the deadline of a client.
  DateTime? _date;

  bool get _isLead => _type == ContactType.lead;
  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final c = widget.existing;
    if (c == null) return;
    _name.text = c.name;
    _company.text = c.company ?? '';
    _email.text = c.email ?? '';
    _phone.text = c.phone ?? '';
    _service.text = c.service ?? '';
    _history.text = c.notes ?? '';
    if (c.budgetCents case final cents?) _price.text = formatMoney(cents);
    _status = c.plannedStatus ?? ProjectStatus.inProgress;
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _company,
      _email,
      _phone,
      _service,
      _price,
      _history,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!_formKey.currentState!.validate()) return;
    final price = _price.text.trim();
    final l10n = context.l10n;
    final service = _service.text.trim();
    final draft = ContactDraft(
      type: _type,
      name: _name.text,
      company: _company.text,
      email: _email.text,
      phone: _phone.text,
      service: _service.text,
      priceCents: price.isEmpty ? null : parseCents(price),
      date: _date,
      status: _status,
      history: _history.text,
      followUpNote: service.isEmpty
          ? l10n.customersFirstFollowUp
          : l10n.customersFollowUpOn(service),
    );
    final cubit = context.read<AddContactCubit>();
    final existing = widget.existing;
    if (existing != null) {
      await cubit.update(existing, draft);
    } else {
      await cubit.save(draft);
    }
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final name = _name.text.trim();
    final message = _isEdit
        ? l10n.customersSaved
        : _isLead
        ? l10n.customersAddedToLeads(name)
        : l10n.customersAddedToClients(name);
    Navigator.of(context).pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _priceField() => LabeledField(
    label: _isLead
        ? context.l10n.customersFieldBudget
        : context.l10n.customersFieldAgreedPrice,
    controller: _price,
    hint: r'$0.00',
    validator: (v) => validatePrice(v, context.l10n),
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
  );

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final l10n = context.l10n;
    const gap = SizedBox(height: 16);

    Widget pair(Widget left, Widget right) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: left),
        const SizedBox(width: 12),
        Expanded(child: right),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: constraints.maxHeight - 8),
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: context.colors.textMuted.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.pagePadding,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isEdit
                                ? (_isLead
                                      ? l10n.customersEditLead
                                      : l10n.customersEditClient)
                                : _isLead
                                ? l10n.customersAddLeadTitle
                                : l10n.customersAddClientTitle,
                            style: textTheme.titleLarge,
                          ),
                          Text(
                            _isEdit
                                ? l10n.customersEditSubtitle
                                : l10n.customersAddSubtitle,
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    IconSquareButton(
                      icon: AppIcons.close,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSizes.pagePadding),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Converting is its own action on the detail screen.
                        if (!_isEdit) ...[
                          SegmentedToggle<ContactType>(
                            segments: {
                              ContactType.lead: l10n.customersLeadChip,
                              ContactType.client: l10n.customersClientChip,
                            },
                            value: _type,
                            onChanged: (type) => setState(() => _type = type),
                          ),
                          gap,
                        ],
                        LabeledField(
                          label: l10n.customersFieldFullName,
                          controller: _name,
                          hint: _isLead
                              ? l10n.customersHintLeadName
                              : l10n.customersHintClientName,
                          validator: (v) => validateName(v, l10n),
                        ),
                        gap,
                        LabeledField(
                          label: l10n.customersFieldCompany,
                          controller: _company,
                          hint: l10n.customersHintOptional,
                        ),
                        gap,
                        pair(
                          LabeledField(
                            label: l10n.customersFieldEmail,
                            controller: _email,
                            hint: 'name@company.com',
                            keyboardType: TextInputType.emailAddress,
                            validator: (v) => validateEmail(v, l10n),
                          ),
                          LabeledField(
                            label: l10n.customersFieldPhone,
                            controller: _phone,
                            hint: l10n.customersPhoneHint,
                            keyboardType: TextInputType.phone,
                            validator: (v) => validatePhone(v, l10n),
                          ),
                        ),
                        gap,
                        LabeledField(
                          label: l10n.customersFieldService,
                          controller: _service,
                          hint: l10n.customersHintService,
                        ),
                        gap,
                        // When editing, a client's price and deadline belong
                        // to their projects, and follow-ups have their own
                        // screen, so only a lead's budget stays.
                        if (!_isEdit)
                          pair(
                            _priceField(),
                            DateField(
                              label: _isLead
                                  ? l10n.customersFieldFollowUp
                                  : l10n.customersFieldDeadline,
                              value: _date,
                              onChanged: (d) => setState(() => _date = d),
                            ),
                          )
                        else if (_isLead)
                          _priceField(),
                        if (!_isEdit || _isLead) ...[
                          gap,
                          FieldLabel(l10n.customersFieldPlannedStatus),
                          ChoiceChipsRow<ProjectStatus>(
                            options: ProjectStatus.activeValues,
                            value: _status,
                            display: l10n.projectStatus,
                            onChanged: (s) => setState(() => _status = s),
                          ),
                          gap,
                        ],
                        LabeledField(
                          label: l10n.customersFieldNotes,
                          controller: _history,
                          hint: l10n.customersHintHistory,
                          maxLines: 3,
                        ),
                        const SizedBox(height: 20),
                        BlocBuilder<AddContactCubit, bool>(
                          builder: (context, saving) => PrimaryButton(
                            label: _isEdit
                                ? l10n.customersSaveChanges
                                : _isLead
                                ? l10n.customersAddLeadButton
                                : l10n.customersAddClientButton,
                            icon: _isEdit ? AppIcons.check : AppIcons.add,
                            onPressed: saving ? null : _submit,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
