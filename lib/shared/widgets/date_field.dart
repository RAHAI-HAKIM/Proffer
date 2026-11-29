import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../core/clock.dart';
import '../../core/dates.dart';
import '../../core/icons.dart';
import 'field_label.dart';

/// A labelled box that opens the date picker. [onChanged] gets a date only.
class DateField extends StatelessWidget {
  const DateField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final DateTime? value;
  final ValueChanged<DateTime> onChanged;

  Future<void> _pick(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final today = AppClock.today;
    final picked = await showDatePicker(
      context: context,
      initialDate: value ?? today,
      currentDate: today,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) onChanged(dateOnly(picked));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final date = value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        FieldLabel(label),
        InkWell(
          onTap: () => _pick(context),
          borderRadius: BorderRadius.circular(AppRadius.field),
          child: InputDecorator(
            decoration: const InputDecoration(
              contentPadding: EdgeInsets.symmetric(horizontal: 12),
            ),
            child: SizedBox(
              height: AppSizes.minTapTarget,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      date == null ? 'Pick a date' : formatDate(date),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium?.copyWith(
                        color: date == null ? colors.textMuted : colors.text,
                      ),
                    ),
                  ),
                  AppIcon(AppIcons.calendar, size: 18, color: colors.textMuted),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
