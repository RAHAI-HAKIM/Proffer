import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/models.dart';
import '../../../domain/repository.dart';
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

String _sortLabel(CustomerSort sort) => switch (sort) {
  CustomerSort.recent => 'Recent',
  CustomerSort.newest => 'Newest',
  CustomerSort.name => 'Name',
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
      title: 'Sort by',
      subtitle: 'Choose how the list is ordered',
      builder: (sheetContext) => _SortOptions(current: cubit.state.sort),
    );
    if (picked != null) cubit.setSort(picked);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;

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
              eyebrow: 'Relationships',
              title: 'Customers',
              action: PrimaryButton(
                label: 'Add',
                icon: AppIcons.add,
                expand: false,
                onPressed: () =>
                    showAddContactSheet(context, initialType: state.segment),
              ),
            ),
            const SizedBox(height: 16),
            SegmentedToggle<ContactType>(
              segments: const {
                ContactType.lead: 'Leads',
                ContactType.client: 'Clients',
              },
              counts: {
                ContactType.lead: state.leadCount,
                ContactType.client: state.clientCount,
              },
              value: state.segment,
              onChanged: cubit.setSegment,
            ),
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
                      hintText: isLeads ? 'Search leads' : 'Search clients',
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
                  label: _sortLabel(state.sort),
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
                    isLeads ? 'All leads' : 'All clients',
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
                            _sortLabel(state.sort),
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
                    ? (isLeads ? 'No leads yet.' : 'No clients yet.')
                    : 'Nothing matches "${state.query.trim()}".',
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
    const hints = {
      CustomerSort.recent: 'Last updated first',
      CustomerSort.newest: 'Last added first',
      CustomerSort.name: 'Alphabetical',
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
                        Text(_sortLabel(sort), style: textTheme.titleSmall),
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
