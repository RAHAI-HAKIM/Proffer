import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/dates.dart';
import '../../../core/money.dart';
import '../../../domain/models.dart';
import '../../../domain/repository.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/widgets.dart';
import '../cubit/project_cubit.dart';
import '../project_labels.dart';

class ProjectDetailScreen extends StatelessWidget {
  const ProjectDetailScreen({super.key, required this.projectId});

  final String projectId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => ProjectDetailCubit(
      projectId: projectId,
      projects: context.read<Repository<Project>>(),
      contacts: context.read<Repository<Contact>>(),
    ),
    child: BlocBuilder<ProjectDetailCubit, ProjectDetailState>(
      builder: (context, state) {
        final l10n = context.l10n;
        if (state.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        final project = state.project;
        if (project == null) {
          return Center(child: EmptyState(message: l10n.projectsNotFound));
        }
        return ListView(
          key: ValueKey(projectId),
          padding: const EdgeInsets.all(AppSizes.pagePadding),
          children: [
            Row(
              children: [
                IconSquareButton(
                  icon: AppIcons.back,
                  onPressed: () => Navigator.of(context).pop(),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: PageHeader(
                    eyebrow: l10n.projectsDetailEyebrow,
                    title: project.title,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            AppCard(
              child: Column(
                children: [
                  SummaryRow(
                    label: l10n.projectsAgreedPrice,
                    value: formatMoney(
                      project.agreedPriceCents,
                      decimals: true,
                    ),
                  ),
                  SummaryRow(
                    label: l10n.projectsDeadline,
                    value: project.deadline == null
                        ? l10n.projectsNoDeadline
                        : formatDate(project.deadline!),
                  ),
                  SummaryRow(
                    label: l10n.projectsQuote,
                    value: project.quoteId ?? '-',
                  ),
                  SummaryRow(
                    label: l10n.projectsStatus,
                    value: l10n.projectStatus(project.status),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    state.contact?.name ?? l10n.projectsUnknownContact,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    state.contact?.displayCompany ??
                        l10n.projectsUnknownContact,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ChoiceChipsRow<ProjectStatus>(
              options: ProjectStatus.activeValues,
              value: ProjectStatus.activeValues.contains(project.status)
                  ? project.status
                  : null,
              display: l10n.projectStatus,
              onChanged: state.isUpdating
                  ? (_) {}
                  : (status) => unawaited(_updateStatus(context, status)),
            ),
            if (state.error != null) ...[
              const SizedBox(height: 12),
              Text(
                l10n.projectsStatusUpdateError,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: context.colors.danger),
              ),
            ],
          ],
        );
      },
    ),
  );

  Future<void> _updateStatus(BuildContext context, ProjectStatus status) async {
    final cubit = context.read<ProjectDetailCubit>();
    final updated = await cubit.updateStatus(status);
    if (!context.mounted) return;
    if (updated) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.projectsStatusUpdated)),
      );
    }
  }
}
