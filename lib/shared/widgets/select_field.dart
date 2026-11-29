import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../core/icons.dart';
import 'field_label.dart';

/// A labelled drop-down. A [value] that is not in [options] shows as empty.
class SelectField<T> extends StatelessWidget {
  const SelectField({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.display,
    required this.onChanged,
  });

  final String label;
  final T? value;
  final List<T> options;

  /// The text shown for an option.
  final String Function(T) display;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        FieldLabel(label),
        InputDecorator(
          decoration: const InputDecoration(
            contentPadding: EdgeInsets.symmetric(horizontal: 12),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              value: options.contains(value) ? value : null,
              isExpanded: true,
              hint: Text(
                'Select',
                style: textTheme.bodyMedium?.copyWith(color: colors.textMuted),
              ),
              style: textTheme.bodyMedium,
              dropdownColor: colors.surface,
              borderRadius: BorderRadius.circular(AppRadius.field),
              icon: AppIcon(
                AppIcons.chevronDown,
                size: 18,
                color: colors.textMuted,
              ),
              items: [
                for (final option in options)
                  DropdownMenuItem<T>(
                    value: option,
                    child: Text(
                      display(option),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (picked) {
                if (picked != null) onChanged(picked);
              },
            ),
          ),
        ),
      ],
    );
  }
}
