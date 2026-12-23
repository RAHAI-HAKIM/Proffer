import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/clock.dart';
import '../../../core/ids.dart';
import '../../../core/money.dart';
import '../../../domain/client_records.dart';
import '../../../domain/models.dart';
import '../../../domain/repository.dart';
import '../../../l10n/app_localizations.dart';
import '../contact_links.dart';

/// What the add sheet collected, before it becomes records.
class ContactDraft {
  const ContactDraft({
    required this.type,
    required this.name,
    this.company,
    this.email,
    this.phone,
    this.service,
    this.priceCents,
    this.date,
    this.status = ProjectStatus.inProgress,
    this.history,
    this.followUpNote,
  });

  final ContactType type;
  final String name;
  final String? company, email, phone, service, history;

  /// Possible price of a lead, or agreed price of a client.
  final int? priceCents;

  /// Follow-up date of a lead, or deadline of a client.
  final DateTime? date;

  /// Planned status of a lead, or status of a client's project.
  final ProjectStatus status;

  /// The note of a lead's first follow-up, in the app language.
  final String? followUpNote;
}

/// The records one saved draft produces.
class NewContactRecords {
  const NewContactRecords({required this.contact, this.followUp, this.project});

  final Contact contact;
  final FollowUp? followUp;
  final Project? project;
}

String? _clean(String? s) {
  final t = s?.trim();
  return t == null || t.isEmpty ? null : t;
}

/// A lead gets a follow-up when a date was picked. A client gets a project
/// when both the service and the price are filled.
NewContactRecords buildContactRecords(
  ContactDraft d, {
  required DateTime now,
  String Function() makeId = newId,
}) {
  final isLead = d.type == ContactType.lead;
  final service = _clean(d.service);
  final contact = Contact(
    id: makeId(),
    type: d.type,
    name: d.name.trim(),
    company: _clean(d.company),
    email: _clean(d.email),
    phone: normalizePhone(d.phone),
    service: service,
    budgetCents: isLead ? d.priceCents : null,
    stage: isLead ? LeadStage.newLead : null,
    plannedStatus: isLead ? d.status : null,
    notes: _clean(d.history),
    createdAt: now,
    updatedAt: now,
  );

  final date = d.date;
  return NewContactRecords(
    contact: contact,
    followUp: isLead && date != null
        ? FollowUp(
            id: makeId(),
            contactId: contact.id,
            dueDate: DateTime(date.year, date.month, date.day),
            note:
                d.followUpNote ??
                (service == null ? 'First follow-up' : 'Follow up on $service'),
          )
        : null,
    project: isLead
        ? null
        : clientProject(
            id: makeId(),
            contactId: contact.id,
            title: service,
            agreedPriceCents: d.priceCents,
            status: d.status,
            createdAt: now,
            deadline: date,
          ),
  );
}

/// The edited [existing] contact, built in full because `copyWith` cannot
/// clear a field. Its id, type, stage and creation date are kept.
Contact updateContactFromDraft(Contact existing, ContactDraft d, DateTime now) {
  final isLead = existing.type == ContactType.lead;
  return Contact(
    id: existing.id,
    type: existing.type,
    name: d.name.trim(),
    company: _clean(d.company),
    email: _clean(d.email),
    phone: normalizePhone(d.phone),
    service: _clean(d.service),
    budgetCents: isLead ? d.priceCents : existing.budgetCents,
    stage: existing.stage,
    plannedStatus: isLead ? d.status : null,
    notes: _clean(d.history),
    createdAt: existing.createdAt,
    updatedAt: now,
  );
}

String? validateName(String? value, AppLocalizations l10n) =>
    _clean(value) == null ? l10n.customersEnterName : null;

String? validateEmail(String? value, AppLocalizations l10n) {
  final v = _clean(value);
  if (v == null) return null;
  return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)
      ? null
      : l10n.customersEnterEmail;
}

/// Optional; when filled: digits, spaces, `+`, `-`, `.` and brackets only,
/// with 8 to 15 digits.
String? validatePhone(String? value, AppLocalizations l10n) {
  final v = _clean(value);
  if (v == null) return null;
  final digits = v.replaceAll(RegExp(r'\D'), '').length;
  final ok =
      RegExp(r'^[0-9+\-().\s]+$').hasMatch(v) && digits >= 8 && digits <= 15;
  return ok ? null : l10n.customersEnterPhone;
}

/// Optional, but when filled it must be an amount above zero.
String? validatePrice(String? value, AppLocalizations l10n) {
  final v = _clean(value);
  if (v == null) return null;
  final cents = parseCents(v);
  if (cents == null) return l10n.customersEnterAmount;
  if (cents <= 0) return l10n.customersAmountPositive;
  return null;
}

/// Saves a new lead or client, with its follow-up or project.
/// The state is true while saving.
class AddContactCubit extends Cubit<bool> {
  AddContactCubit({
    required this.contacts,
    required this.followUps,
    required this.projects,
  }) : super(false);

  final Repository<Contact> contacts;
  final Repository<FollowUp> followUps;
  final Repository<Project> projects;

  Future<NewContactRecords?> save(ContactDraft draft) async {
    if (state) return null;
    emit(true);
    final records = buildContactRecords(draft, now: AppClock.now());
    await contacts.save(records.contact);
    if (records.followUp case final f?) await followUps.save(f);
    if (records.project case final p?) await projects.save(p);
    if (!isClosed) emit(false);
    return records;
  }

  /// Saves the edited contact; follow-ups and projects are left alone.
  Future<Contact?> update(Contact existing, ContactDraft draft) async {
    if (state) return null;
    emit(true);
    final contact = updateContactFromDraft(existing, draft, AppClock.now());
    await contacts.save(contact);
    if (!isClosed) emit(false);
    return contact;
  }
}
