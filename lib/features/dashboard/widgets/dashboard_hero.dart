import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/money.dart';
import '../../../domain/models.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/widgets.dart';

/// "Expected this month", what was collected and what is outstanding,
/// and the newest leads waiting for a reply.
class DashboardHero extends StatelessWidget {
  const DashboardHero({
    super.key,
    required this.expectedCents,
    required this.collectedCents,
    required this.outstandingCents,
    required this.trend,
    required this.hotLeads,
    required this.onReviewNewest,
  });

  final int expectedCents, collectedCents, outstandingCents;

  /// Tenths of a percent against last month; null hides the chip.
  final int? trend;
  final List<Contact> hotLeads;
  final VoidCallback onReviewNewest;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final muted = textTheme.bodyMedium?.copyWith(color: colors.onHeroMuted);
    final l10n = context.l10n;

    Widget figure(int cents, String label) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          formatMoney(cents),
          style: textTheme.titleMedium?.copyWith(color: colors.onHero),
        ),
        Text(label, style: muted),
      ],
    );

    return HeroCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(l10n.dashboardExpectedThisMonth, style: muted),
              ),
              if (trend case final trend?) _TrendChip(trend: trend),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: MoneyText(
              cents: expectedCents,
              style: textTheme.displaySmall?.copyWith(color: colors.onHero),
            ),
          ),
          const SizedBox(height: 14),
          IntrinsicHeight(
            child: Row(
              children: [
                figure(collectedCents, l10n.dashboardCollected),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: VerticalDivider(
                    width: 1,
                    color: colors.onHeroMuted.withValues(alpha: 0.3),
                  ),
                ),
                figure(outstandingCents, l10n.dashboardOutstanding),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Divider(color: colors.onHeroMuted.withValues(alpha: 0.3)),
          ),
          // A Wrap, so on a narrow phone the button drops under the text
          // instead of squeezing it onto four lines.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 12,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.dashboardWaitingForYou, style: muted),
                  Text(
                    l10n.dashboardHotLeads(hotLeads.length),
                    style: textTheme.titleSmall?.copyWith(
                      color: colors.accent,
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
              _ReviewButton(leads: hotLeads, onPressed: onReviewNewest),
            ],
          ),
        ],
      ),
    );
  }
}

/// `+12.4%`, written the app language's way; `+999%` at most.
String formatTrend(int trend) {
  final format = NumberFormat.percentPattern()..maximumFractionDigits = 1;
  final text = format.format(trend.clamp(-9990, 9990) / 1000);
  return trend > 0 ? '+$text' : text;
}

class _TrendChip extends StatelessWidget {
  const _TrendChip({required this.trend});

  final int trend;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = trend < 0 ? colors.onHero : colors.accent;
    return Tooltip(
      message: context.l10n.dashboardTrendHint,
      triggerMode: TooltipTriggerMode.tap,
      showDuration: const Duration(seconds: 4),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.heroChip,
          borderRadius: BorderRadius.circular(AppRadius.button),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (trend != 0) ...[
                Transform.flip(
                  flipY: trend < 0,
                  child: AppIcon(AppIcons.trend, size: 16, color: color),
                ),
                const SizedBox(width: 4),
              ],
              Text(
                formatTrend(trend),
                style: Theme.of(context).textTheme.labelMedium
                    ?.copyWith(color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReviewButton extends StatelessWidget {
  const _ReviewButton({required this.leads, required this.onPressed});

  final List<Contact> leads;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    const size = 28.0;
    const overlap = 6.0;
    return Material(
      color: colors.heroChip,
      borderRadius: BorderRadius.circular(AppRadius.button),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.minTapTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (leads.isNotEmpty) ...[
                  SizedBox(
                    width: size + 4 + (leads.length - 1) * (size + 4 - overlap),
                    height: size + 4,
                    child: Stack(
                      children: [
                        for (final (i, lead) in leads.indexed)
                          Positioned(
                            left: i * (size + 4 - overlap),
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                color: colors.heroChip,
                                shape: BoxShape.circle,
                              ),
                              child: ClipOval(
                                child: InitialsAvatar(
                                  name: lead.name,
                                  size: size,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                // Shrinks rather than overflows when the label runs long.
                Flexible(
                  child: Text(
                    context.l10n.dashboardReviewNewest,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelLarge
                        ?.copyWith(color: colors.onHero),
                  ),
                ),
                const SizedBox(width: 6),
                AppIcon(AppIcons.arrowRight, size: 18, color: colors.onHero),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
