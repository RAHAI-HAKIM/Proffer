import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_routes.dart';
import '../../../domain/models.dart';
import '../../../domain/repository.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/widgets.dart';
import '../cubit/customers_cubit.dart';
import '../widgets/add_contact_sheet.dart';
import '../widgets/contact_cards.dart';
import '../widgets/lead_pipeline_card.dart';

/// Leads and clients: segments, search, sort, pipeline and cards.
class CustomersScreen extends StatelessWidget {
  const CustomersScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => CustomersCubit(
      contacts: context.read<Repository<Contact>>(),
      followUps: context.read<Repository<FollowUp>>(),
      projects: context.read<Repository<Project>>(),
      payments: context.read<Repository<Payment>>(),
    ),
    child: const _CustomersView(),
  );
}

String _sortLabel(AppLocalizations l10n, CustomerSort sort) => switch (sort) {
  CustomerSort.recent => l10n.customersSortRecent,
  CustomerSort.newest => l10n.customersSortNewest,
  CustomerSort.name => l10n.customersSortName,
};

class _CustomersView extends StatefulWidget {
  const _CustomersView();

  @override
  State<_CustomersView> createState() => _CustomersViewState();
}

class _CustomersViewState extends State<_CustomersView> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _pickSort(BuildContext context) async {
    final cubit = context.read<CustomersCubit>();
    final picked = await showAppSheet<CustomerSort>(
      context,
      title: context.l10n.customersSortBy,
      subtitle: context.l10n.customersSortSubtitle,
      builder: (sheetContext) => _SortOptions(current: cubit.state.sort),
    );
    if (picked != null) cubit.setSort(picked);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;
    final l10n = context.l10n;

    return BlocBuilder<CustomersCubit, CustomersState>(
      builder: (context, state) {
        final cubit = context.read<CustomersCubit>();
        final isLeads = state.segment == ContactType.lead;
        final leads = state.visibleLeads;
        final clients = state.visibleClients;
        final isEmpty = isLeads ? leads.isEmpty : clients.isEmpty;

        return ListView(
          padding: const EdgeInsets.all(AppSizes.pagePadding),
          children: [
            PageHeader(
              eyebrow: l10n.customersEyebrow,
              title: l10n.customersTitle,
              action: PrimaryButton(
                label: l10n.customersAdd,
                icon: AppIcons.add,
                expand: false,
                onPressed: () =>
                    showAddContactSheet(context, initialType: state.segment),
              ),
            ),
            const SizedBox(height: 16),
            SegmentedToggle<ContactType>(
              segments: {
                ContactType.lead: l10n.customersLeadsTab,
                ContactType.client: l10n.customersClientsTab,
              },
              counts: {
                ContactType.lead: state.leadCount,
                ContactType.client: state.clientCount,
              },
              value: state.segment,
              onChanged: cubit.setSegment,
            ),
            if (isLeads) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: SecondaryButton(
                  label: l10n.intakeEntryPoint,
                  icon: AppIcons.arrowRight,
                  onPressed: () =>
                      Navigator.of(context).pushNamed(AppRoutes.incomingLeads),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _search,
                    onChanged: cubit.search,
                    textInputAction: TextInputAction.search,
                    onTapOutside: (_) =>
                        FocusManager.instance.primaryFocus?.unfocus(),
                    decoration: InputDecoration(
                      hintText: isLeads
                          ? l10n.customersSearchLeads
                          : l10n.customersSearchClients,
                      prefixIcon: Padding(
                        padding: const EdgeInsets.only(left: 12, right: 8),
                        child: AppIcon(
                          AppIcons.search,
                          color: colors.textMuted,
                        ),
                      ),
                      prefixIconConstraints: const BoxConstraints(
                        minHeight: AppSizes.minTapTarget,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 15,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SecondaryButton(
                  label: _sortLabel(l10n, state.sort),
                  icon: AppIcons.filter,
                  onPressed: () => _pickSort(context),
                ),
              ],
            ),
            if (isLeads) ...[
              const SizedBox(height: 16),
              LeadPipelineCard(counts: state.stageCounts),
            ],
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: Text(
                    isLeads ? l10n.customersAllLeads : l10n.customersAllClients,
                    style: textTheme.titleMedium,
                  ),
                ),
                InkWell(
                  onTap: () => _pickSort(context),
                  borderRadius: BorderRadius.circular(AppRadius.chip),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppSizes.minTapTarget,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _sortLabel(l10n, state.sort),
                            style: textTheme.bodyMedium?.copyWith(
                              color: colors.textMuted,
                            ),
                          ),
                          const SizedBox(width: 4),
                          AppIcon(
                            AppIcons.chevronDown,
                            size: 18,
                            color: colors.textMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (state.loaded && isEmpty)
              EmptyState(
                message: state.query.trim().isEmpty
                    ? (isLeads
                          ? l10n.customersNoLeads
                          : l10n.customersNoClients)
                    : l10n.customersNoMatch(state.query.trim()),
              ),
            if (isLeads)
              for (final row in leads)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: LeadCard(key: ValueKey(row.contact.id), row: row),
                )
            else
              for (final row in clients)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: ClientCard(key: ValueKey(row.contact.id), row: row),
                ),
          ],
        );
      },
    );
  }
}

/// The three sort options; pops the one picked.
class _SortOptions extends StatelessWidget {
  const _SortOptions({required this.current});

  final CustomerSort current;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final l10n = context.l10n;
    final hints = {
      CustomerSort.recent: l10n.customersSortRecentHint,
      CustomerSort.newest: l10n.customersSortNewestHint,
      CustomerSort.name: l10n.customersSortNameHint,
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final sort in CustomerSort.values)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              onTap: () => Navigator.of(context).pop(sort),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _sortLabel(l10n, sort),
                          style: textTheme.titleSmall,
                        ),
                        Text(hints[sort]!, style: textTheme.bodySmall),
                      ],
                    ),
                  ),
                  if (sort == current)
                    AppIcon(AppIcons.check, color: colors.success),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
