import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_routes.dart';
import '../../../core/dates.dart';
import '../../../core/money.dart';
import '../../../domain/models.dart';
import '../../../domain/repository.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/widgets.dart';
import '../cubit/project_cubit.dart';
import '../project_labels.dart';

class ProjectListScreen extends StatelessWidget {
  const ProjectListScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => ProjectsCubit(
      projects: context.read<Repository<Project>>(),
      contacts: context.read<Repository<Contact>>(),
    ),
    child: BlocBuilder<ProjectsCubit, ProjectsState>(
      builder: (context, state) {
        final l10n = context.l10n;
        if (state.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state.error != null) {
          return Center(child: EmptyState(message: l10n.projectsLoadError));
        }
        return ListView(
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
                    eyebrow: 'Proffer',
                    title: l10n.projectsTitle,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (state.projects.isEmpty)
              EmptyState(message: l10n.projectsEmpty)
            else
              for (final project in state.projects) ...[
                AppCard(
                  onTap: () => Navigator.of(
                    context,
                  ).pushNamed(AppRoutes.projectDetail, arguments: project.id),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              project.title,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          StatusChip(
                            label: l10n.projectStatus(project.status),
                            tone: l10n.projectStatusTone(project.status),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        state.contactsById[project.contactId]?.name ??
                            l10n.projectsUnknownContact,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              formatMoney(project.agreedPriceCents),
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                          ),
                          Text(
                            project.deadline == null
                                ? l10n.projectsNoDeadline
                                : formatDate(project.deadline!),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
          ],
        );
      },
    ),
  );
}
