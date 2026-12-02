import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_routes.dart';
import '../../../app/shell_cubit.dart';
import '../../../core/clock.dart';
import '../../../core/dates.dart';
import '../../../core/money.dart';
import '../../../domain/models.dart';
import '../../../domain/repository.dart';
import '../../../shared/widgets/widgets.dart';
import '../cubit/dashboard_cubit.dart';
import '../../customers/widgets/add_contact_sheet.dart';
import '../widgets/dashboard_hero.dart';
import '../widgets/dashboard_sections.dart';
import '../widgets/glance_tile.dart';

/// The Overview tab: this month's money, leads, quotes and follow-ups.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => DashboardCubit(
      contacts: context.read<Repository<Contact>>(),
      followUps: context.read<Repository<FollowUp>>(),
      projects: context.read<Repository<Project>>(),
      quotes: context.read<Repository<Quote>>(),
      payments: context.read<Repository<Payment>>(),
    ),
    child: const _DashboardView(),
  );
}

String _greeting(DateTime now) => switch (now.hour) {
  < 12 => 'Good morning, Alex',
  < 18 => 'Good afternoon, Alex',
  _ => 'Good evening, Alex',
};

class _DashboardView extends StatelessWidget {
  const _DashboardView();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;
    void goTo(AppTab tab) => context.read<ShellCubit>().go(tab);
    void openFollowUps() =>
        Navigator.of(context).pushNamed(AppRoutes.followUps);

    return BlocBuilder<DashboardCubit, DashboardData>(
      builder: (context, d) => ListView(
        padding: const EdgeInsets.all(AppSizes.pagePadding),
        children: [
          PageHeader(
            eyebrow: formatLongDate(AppClock.today),
            title: _greeting(AppClock.now()),
            action: IconSquareButton(
              icon: AppIcons.bell,
              badge: d.overdueFollowUps > 0,
              onPressed: openFollowUps,
            ),
          ),
          const SizedBox(height: 20),
          DashboardHero(
            expectedCents: d.expectedCents,
            collectedCents: d.collectedCents,
            outstandingCents: d.outstandingCents,
            hotLeads: d.hotLeads,
            onReviewNewest: () => goTo(AppTab.customers),
          ),
          const SizedBox(height: 28),
          _SectionHeader(
            title: 'At a glance',
            // The month is static in the MVP.
            trailing: InkWell(
              onTap: () => showComingSoon(context),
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
                        formatMonthName(AppClock.today),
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
          ),
          const SizedBox(height: 8),
          _TileRow(
            left: GlanceTile(
              icon: AppIcons.users,
              tone: GlanceTone.purple,
              count: d.activeLeads,
              label: 'Active leads',
              footer: '${d.newLeadsThisWeek} new this week',
              onTap: () => goTo(AppTab.customers),
            ),
            right: GlanceTile(
              icon: AppIcons.document,
              tone: GlanceTone.blue,
              count: d.openQuotes,
              label: 'Open quotes',
              footer: '${formatMoney(d.openQuotesCents)} total',
              onTap: () => goTo(AppTab.quotes),
            ),
          ),
          const SizedBox(height: 12),
          _TileRow(
            left: GlanceTile(
              icon: AppIcons.clock,
              tone: GlanceTone.neutral,
              count: d.openFollowUps,
              label: 'Follow-ups',
              footer: d.overdueFollowUps > 0
                  ? '${d.overdueFollowUps} overdue'
                  : 'None overdue',
              footerIsAlert: d.overdueFollowUps > 0,
              onTap: openFollowUps,
            ),
            right: GlanceTile(
              icon: AppIcons.checkCircle,
              tone: GlanceTone.lime,
              count: d.paidInvoices,
              label: 'Paid invoices',
              footer: '${formatMoney(d.collectedCents)} received',
              onTap: () => goTo(AppTab.payments),
            ),
          ),
          const SizedBox(height: 28),
          _SectionHeader(
            title: "Today's focus",
            trailing: TextButton(
              onPressed: openFollowUps,
              style: TextButton.styleFrom(
                foregroundColor: colors.textMuted,
                textStyle: textTheme.bodyMedium,
                minimumSize: const Size(0, AppSizes.minTapTarget),
              ),
              child: const Text('View all'),
            ),
          ),
          const SizedBox(height: 8),
          TodaysFocusCard(items: d.focus, onOpen: openFollowUps),
          const SizedBox(height: 28),
          const _SectionHeader(title: 'Recent activity'),
          const SizedBox(height: 12),
          RecentActivityCard(items: d.activity),
          const SizedBox(height: 28),
          const _SectionHeader(title: 'Quick actions'),
          const SizedBox(height: 12),
          QuickActions(
            onAddLead: () => showAddContactSheet(context),
            onNewQuote: () => goTo(AppTab.quotes),
            // TODO(shared): the record payment sheet reads PaymentsCubit,
            // which only the Payments tab provides, so open that tab.
            onRecordPayment: () => goTo(AppTab.payments),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(title, style: Theme.of(context).textTheme.titleMedium),
      ),
      ?trailing,
    ],
  );
}

/// Two tiles side by side, as tall as the taller one.
class _TileRow extends StatelessWidget {
  const _TileRow({required this.left, required this.right});

  final Widget left, right;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: left),
        const SizedBox(width: 12),
        Expanded(child: right),
      ],
    ),
  );
}
