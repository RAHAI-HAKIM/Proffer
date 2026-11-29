import 'package:material_ui/material_ui.dart';

import '../../core/money.dart';

/// An amount with two decimals, such as `$8,930.00`.
///
/// Without a [style] it uses `displaySmall` in the surrounding text colour,
/// so it reads correctly on a hero card and on a page.
class MoneyText extends StatelessWidget {
  const MoneyText({
    super.key,
    required this.cents,
    this.style,
    this.mutedDecimals = true,
  });

  final int cents;
  final TextStyle? style;

  /// Draws the decimals smaller and faded.
  final bool mutedDecimals;

  @override
  Widget build(BuildContext context) {
    final ambient = DefaultTextStyle.of(context).style;
    final base =
        style ??
        Theme.of(context).textTheme.displaySmall!
            .copyWith(color: ambient.color);
    final effective = ambient.merge(base);

    final text = formatMoney(cents, decimals: true);
    final dot = text.lastIndexOf('.');

    return Text.rich(
      TextSpan(
        text: text.substring(0, dot),
        children: [
          TextSpan(
            text: text.substring(dot),
            style: mutedDecimals
                ? TextStyle(
                    fontSize: (effective.fontSize ?? 14) * 0.6,
                    color: effective.color?.withValues(alpha: 0.55),
                  )
                : null,
          ),
        ],
      ),
      style: base,
      maxLines: 1,
    );
  }
}
