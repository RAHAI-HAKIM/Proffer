import '../../domain/models.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/widgets.dart';

extension ProjectLabels on AppLocalizations {
  String projectStatus(ProjectStatus status) => switch (status) {
    ProjectStatus.inProgress => projectsStatusInProgress,
    ProjectStatus.delivered => projectsStatusDelivered,
    ProjectStatus.completed => projectsStatusCompleted,
    ProjectStatus.cancelled => projectsStatusCancelled,
  };

  ChipTone projectStatusTone(ProjectStatus status) => switch (status) {
    ProjectStatus.inProgress => ChipTone.lime,
    ProjectStatus.delivered => ChipTone.success,
    ProjectStatus.completed => ChipTone.success,
    ProjectStatus.cancelled => ChipTone.danger,
  };
}
