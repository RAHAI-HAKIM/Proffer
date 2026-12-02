import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money.dart';
import '../../../domain/models.dart';
import '../../../domain/repository.dart';
import '../../../shared/widgets/widgets.dart';
import '../cubit/add_contact_cubit.dart';

/// The "Add a lead" / "Add a client" sheet. Its title follows the
/// Lead / Client toggle.
Future<void> showAddContactSheet(
  BuildContext context, {
  ContactType initialType = ContactType.lead,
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
      child: _AddContactSheet(initialType: initialType),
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
  const _AddContactSheet({required this.initialType});

  final ContactType initialType;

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
    await context.read<AddContactCubit>().save(
      ContactDraft(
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
      ),
    );
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final name = _name.text.trim();
    Navigator.of(context).pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            _isLead ? '$name added to leads' : '$name added to clients',
          ),
        ),
      );
  }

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
                            _isLead ? 'Add a lead' : 'Add a client',
                            style: textTheme.titleLarge,
                          ),
                          Text(
                            'Capture the relationship in one place',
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
                        SegmentedToggle<ContactType>(
                          segments: const {
                            ContactType.lead: 'Lead',
                            ContactType.client: 'Client',
                          },
                          value: _type,
                          onChanged: (type) => setState(() => _type = type),
                        ),
                        gap,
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
                        pair(
                          LabeledField(
                            label: _isLead ? 'Possible price' : 'Agreed price',
                            controller: _price,
                            hint: r'$0.00',
                            validator: validatePrice,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                          ),
                          DateField(
                            label: _isLead ? 'Follow-up' : 'Deadline',
                            value: _date,
                            onChanged: (d) => setState(() => _date = d),
                          ),
                        ),
                        gap,
                        const FieldLabel('Project status'),
                        ChoiceChipsRow<ProjectStatus>(
                          options: ProjectStatus.values,
                          value: _status,
                          display: _statusLabel,
                          onChanged: (s) => setState(() => _status = s),
                        ),
                        gap,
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
                            label: _isLead ? 'Add lead' : 'Add client',
                            icon: AppIcons.add,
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
