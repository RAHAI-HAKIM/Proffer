import 'package:intl/intl.dart';

import '../../../core/clock.dart';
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

/// `Jun 24, 2026` in English, `24 juin 2026` in French.
// TODO(shared): core/dates.dart formatDate uses the English order in every
// language; this follows the app language instead.
String shortDate(DateTime date) => DateFormat.yMMMd().format(date);

/// "Added 2h ago", "Added 3d ago" or "Added just now", translated.
String addedAgo(AppLocalizations l10n, DateTime createdAt, [DateTime? now]) {
  final diff = (now ?? AppClock.now()).difference(createdAt);
  if (diff.inDays >= 1) return l10n.customersAddedDays(diff.inDays);
  if (diff.inHours >= 1) return l10n.customersAddedHours(diff.inHours);
  if (diff.inMinutes >= 1) return l10n.customersAddedMinutes(diff.inMinutes);
  return l10n.customersAddedNow;
}
