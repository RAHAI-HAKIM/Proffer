import 'package:material_ui/material_ui.dart';

import '../../../core/money.dart';
import '../../../domain/models.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/widgets.dart';
import '../cubit/add_contact_cubit.dart';
import '../cubit/contact_detail_cubit.dart';
import 'customer_labels.dart';

/// Asks for the client's first project, filled in from the lead: the
/// service as its title, the budget as its price, the planned status.
/// Null when closed without converting.
Future<FirstProject?> showConvertSheet(BuildContext context, Contact lead) {
  final l10n = context.l10n;
  return showAppSheet<FirstProject>(
    context,
    title: l10n.customersConvertTitle(lead.name),
    subtitle: l10n.customersConvertSubtitle,
    builder: (_) => _ConvertForm(lead: lead),
  );
}

class _ConvertForm extends StatefulWidget {
  const _ConvertForm({required this.lead});

  final Contact lead;

  @override
  State<_ConvertForm> createState() => _ConvertFormState();
}

class _ConvertFormState extends State<_ConvertForm> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.lead.service);
  late final _price = TextEditingController(
    text: switch (widget.lead.budgetCents) {
      final cents? => formatMoney(cents),
      null => '',
    },
  );
  late ProjectStatus _status =
      widget.lead.plannedStatus ?? ProjectStatus.inProgress;
  DateTime? _deadline;

  @override
  void dispose() {
    _title.dispose();
    _price.dispose();
    super.dispose();
  }

  void _submit() {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!_formKey.currentState!.validate()) return;
    final price = _price.text.trim();
    Navigator.of(context).pop<FirstProject>((
      title: _title.text.trim(),
      priceCents: price.isEmpty ? null : parseCents(price),
      status: _status,
      deadline: _deadline,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    const gap = SizedBox(height: 16);
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LabeledField(
            label: l10n.customersFirstProject,
            controller: _title,
            hint: l10n.customersHintService,
          ),
          gap,
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: LabeledField(
                  label: l10n.customersFieldAgreedPrice,
                  controller: _price,
                  hint: r'$0.00',
                  validator: (v) => validatePrice(v, l10n),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DateField(
                  label: l10n.customersFieldDeadline,
                  value: _deadline,
                  onChanged: (d) => setState(() => _deadline = d),
                ),
              ),
            ],
          ),
          gap,
          FieldLabel(l10n.customersFieldPlannedStatus),
          ChoiceChipsRow<ProjectStatus>(
            options: ProjectStatus.activeValues,
            value: _status,
            display: l10n.projectStatus,
            onChanged: (s) => setState(() => _status = s),
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            label: l10n.customersConvert,
            icon: AppIcons.checkCircle,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
