import 'package:material_ui/material_ui.dart';

import '../../../domain/models.dart';
import '../../../shared/widgets/widgets.dart';

/// Short stage name, as on the lead card chip.
String stageLabel(LeadStage stage) => switch (stage) {
  LeadStage.newLead => 'New',
  LeadStage.contacted => 'Contacted',
  LeadStage.qualified => 'Qualified',
  LeadStage.followUp => 'Follow up',
};

/// The dark card above the leads: one bar segment per stage, its width
/// proportional to the number of leads in that stage.
class LeadPipelineCard extends StatelessWidget {
  const LeadPipelineCard({super.key, required this.counts});

  final Map<LeadStage, int> counts;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final total = counts.values.fold(0, (a, b) => a + b);

    Color colorOf(LeadStage stage) => switch (stage) {
      LeadStage.newLead => colors.pipelineNew,
      LeadStage.contacted => colors.pipelineContacted,
      LeadStage.qualified => colors.pipelineQualified,
      LeadStage.followUp => colors.pipelineFollowUp,
    };

    String legendOf(LeadStage stage) =>
        stage == LeadStage.followUp ? 'Follow-up' : stageLabel(stage);

    final filled = [
      for (final stage in LeadStage.values)
        if ((counts[stage] ?? 0) > 0) stage,
    ];

    return HeroCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Lead pipeline',
                  style: textTheme.bodyMedium?.copyWith(
                    color: colors.onHeroMuted,
                  ),
                ),
              ),
              Text(
                '$total total',
                style: textTheme.titleSmall?.copyWith(color: colors.onHero),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 6,
            child: filled.isEmpty
                ? DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.heroChip,
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: const SizedBox.expand(),
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (i, stage) in filled.indexed) ...[
                        if (i > 0) const SizedBox(width: 6),
                        Expanded(
                          flex: counts[stage]!,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: colorOf(stage),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (final (i, stage) in LeadStage.values.indexed) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Shrinks a little on a 360 dp phone instead of cutting
                      // "Contacted" to "Contact…".
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            legendOf(stage),
                            maxLines: 1,
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.onHeroMuted,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${counts[stage] ?? 0}',
                        style: textTheme.labelMedium?.copyWith(
                          color: colors.onHero,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
