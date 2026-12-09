import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money.dart';
import '../../../domain/models.dart';
import '../../../domain/repository.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/widgets.dart';
import '../cubit/add_contact_cubit.dart';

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

String _statusLabel(ProjectStatus status) => switch (status) {
  ProjectStatus.current => 'Current',
  ProjectStatus.inProgress => 'In progress',
  ProjectStatus.delivered => 'Delivered',
  ProjectStatus.complicated => 'Complicated',
  ProjectStatus.cancelled => 'Cancelled',
};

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
  ProjectStatus _status = ProjectStatus.current;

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
    _status = c.plannedStatus ?? ProjectStatus.current;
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
        ? context.l10n.customersSaved
        : _isLead
        ? '$name added to leads'
        : '$name added to clients';
    Navigator.of(context).pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _priceField() => LabeledField(
    label: _isLead ? 'Possible price' : 'Agreed price',
    controller: _price,
    hint: r'$0.00',
    validator: validatePrice,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
  );

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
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
                                      ? context.l10n.customersEditLead
                                      : context.l10n.customersEditClient)
                                : _isLead
                                ? 'Add a lead'
                                : 'Add a client',
                            style: textTheme.titleLarge,
                          ),
                          Text(
                            _isEdit
                                ? context.l10n.customersEditSubtitle
                                : 'Capture the relationship in one place',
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
                            segments: const {
                              ContactType.lead: 'Lead',
                              ContactType.client: 'Client',
                            },
                            value: _type,
                            onChanged: (type) => setState(() => _type = type),
                          ),
                          gap,
                        ],
                        LabeledField(
                          label: 'Full name',
                          controller: _name,
                          hint: _isLead ? 'Customer name' : 'Client name',
                          validator: validateName,
                        ),
                        gap,
                        LabeledField(
                          label: 'Company',
                          controller: _company,
                          hint: 'Optional',
                        ),
                        gap,
                        pair(
                          LabeledField(
                            label: 'Email',
                            controller: _email,
                            hint: 'name@company.com',
                            keyboardType: TextInputType.emailAddress,
                            validator: validateEmail,
                          ),
                          LabeledField(
                            label: 'Phone',
                            controller: _phone,
                            hint: '+1 555 000 000',
                            keyboardType: TextInputType.phone,
                          ),
                        ),
                        gap,
                        LabeledField(
                          label: 'Service / project',
                          controller: _service,
                          hint: 'e.g. Website redesign',
                        ),
                        gap,
                        // When editing, a client's price and deadline belong
                        // to their projects, and follow-ups have their own
                        // screen, so only a lead's budget stays.
                        if (!_isEdit)
                          pair(
                            _priceField(),
                            DateField(
                              label: _isLead ? 'Follow-up' : 'Deadline',
                              value: _date,
                              onChanged: (d) => setState(() => _date = d),
                            ),
                          )
                        else if (_isLead)
                          _priceField(),
                        if (!_isEdit || _isLead) ...[
                          gap,
                          const FieldLabel('Project status'),
                          ChoiceChipsRow<ProjectStatus>(
                            options: ProjectStatus.values,
                            value: _status,
                            display: _statusLabel,
                            onChanged: (s) => setState(() => _status = s),
                          ),
                          gap,
                        ],
                        LabeledField(
                          label: 'Project history',
                          controller: _history,
                          hint:
                              'Previous work, outcomes, and important context…',
                          maxLines: 3,
                        ),
                        const SizedBox(height: 20),
                        BlocBuilder<AddContactCubit, bool>(
                          builder: (context, saving) => PrimaryButton(
                            label: _isEdit
                                ? context.l10n.customersSaveChanges
                                : _isLead
                                ? 'Add lead'
                                : 'Add client',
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
