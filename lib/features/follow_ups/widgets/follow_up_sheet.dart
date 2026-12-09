import 'package:material_ui/material_ui.dart';

import '../../../core/clock.dart';
import '../../../domain/models.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/widgets.dart';

/// What the follow-up sheet returns: a due date and an optional note.
typedef FollowUpInput = ({DateTime dueDate, String? note});

/// Null when [date] is today or later.
FollowUpDateError? checkFollowUpDate(DateTime? date, DateTime today) {
  if (date == null) return FollowUpDateError.missing;
  if (date.isBefore(today)) return FollowUpDateError.past;
  return null;
}

enum FollowUpDateError { missing, past }

/// Asks for a date and a note. With [existing] it reschedules that
/// follow-up: the date starts at its due date, or today if that has passed.
Future<FollowUpInput?> showFollowUpSheet(
  BuildContext context, {
  required String contactName,
  FollowUp? existing,
}) {
  final l10n = context.l10n;
  return showAppSheet<FollowUpInput>(
    context,
    title: existing == null
        ? l10n.followUpsNewTitle
        : l10n.followUpsRescheduleTitle,
    subtitle: existing == null
        ? l10n.followUpsNewSubtitle(contactName)
        : l10n.followUpsRescheduleSubtitle(contactName),
    builder: (_) => _FollowUpForm(existing: existing),
  );
}

class _FollowUpForm extends StatefulWidget {
  const _FollowUpForm({this.existing});

  final FollowUp? existing;

  @override
  State<_FollowUpForm> createState() => _FollowUpFormState();
}

class _FollowUpFormState extends State<_FollowUpForm> {
  final _formKey = GlobalKey<FormState>();
  late final _note = TextEditingController(text: widget.existing?.note);
  late final DateTime _initialDate;

  @override
  void initState() {
    super.initState();
    final today = AppClock.today;
    final due = widget.existing?.dueDate;
    _initialDate = due == null || due.isBefore(today) ? today : due;
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _submit(DateTime? date) {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!_formKey.currentState!.validate()) return;
    final note = _note.text.trim();
    Navigator.of(context)
        .pop<FollowUpInput>((dueDate: date!, note: note.isEmpty ? null : note));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return Form(
      key: _formKey,
      child: FormField<DateTime>(
        initialValue: _initialDate,
        validator: (date) => switch (checkFollowUpDate(date, AppClock.today)) {
          FollowUpDateError.missing => l10n.followUpsDateRequired,
          FollowUpDateError.past => l10n.followUpsDatePast,
          null => null,
        },
        builder: (field) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DateField(
              label: l10n.followUpsDateLabel,
              value: field.value,
              onChanged: (date) {
                field.didChange(date);
                field.validate();
              },
            ),
            if (field.errorText case final error?)
              Padding(
                padding: const EdgeInsets.only(top: 6, left: 4),
                child: Text(
                  error,
                  style: textTheme.bodySmall?.copyWith(color: colors.danger),
                ),
              ),
            const SizedBox(height: 16),
            LabeledField(
              label: l10n.followUpsNoteLabel,
              controller: _note,
              hint: l10n.followUpsNoteHint,
              maxLines: 2,
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: widget.existing == null
                  ? l10n.followUpsSave
                  : l10n.followUpsReschedule,
              icon: AppIcons.check,
              onPressed: () => _submit(field.value),
            ),
          ],
        ),
      ),
    );
  }
}
