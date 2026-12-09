import '../../../domain/models.dart';
import '../../../l10n/app_localizations.dart';

/// Translated names of the enums shown on B's screens.
extension CustomerLabels on AppLocalizations {
  String stage(LeadStage stage) => switch (stage) {
    LeadStage.newLead => customersStageNew,
    LeadStage.contacted => customersStageContacted,
    LeadStage.qualified => customersStageQualified,
    LeadStage.followUp => customersStageFollowUp,
  };

  String projectStatus(ProjectStatus status) => switch (status) {
    ProjectStatus.current => customersStatusCurrent,
    ProjectStatus.inProgress => customersStatusInProgress,
    ProjectStatus.delivered => customersStatusDelivered,
    ProjectStatus.complicated => customersStatusComplicated,
    ProjectStatus.cancelled => customersStatusCancelled,
  };

  String quoteStatus(QuoteStatus status) => switch (status) {
    QuoteStatus.draft => customersQuoteDraft,
    QuoteStatus.sent => customersQuoteSent,
    QuoteStatus.accepted => customersQuoteAccepted,
    QuoteStatus.rejected => customersQuoteRejected,
  };
}
