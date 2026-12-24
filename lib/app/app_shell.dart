import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../features/customers/screens/customers_screen.dart';
import '../features/dashboard/screens/dashboard_screen.dart';
import '../features/notifications/push_message_listener.dart';
import '../features/notifications/push_service.dart';
import '../features/payments/screens/payments_screen.dart';
import '../features/quotes/screens/quotes_screen.dart';
import '../features/settings/widgets/settings_sheet.dart';
import '../l10n/l10n.dart';
import '../shared/widgets/widgets.dart';
import 'app_routes.dart';
import 'shell_cubit.dart';

/// The header, the four tabs and the bottom bar. Each tab has its own
/// navigator, so pushed screens and sheets leave header and bar visible.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final _navigatorKeys = {
    for (final tab in AppTab.values) tab: GlobalKey<NavigatorState>(),
  };
  bool _settingsOpen = false;
  AppTab? _settingsTab;
  StreamSubscription<String>? _pushRoutes;

  @override
  void initState() {
    super.initState();
    // A tapped notification, or "View" on an in-app message, opens its
    // screen in the visible tab.
    _pushRoutes = context.read<PushService>().openRoute.listen(_openPushRoute);
  }

  @override
  void dispose() {
    _pushRoutes?.cancel();
    super.dispose();
  }

  void _openPushRoute(String route) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final shell = context.read<ShellCubit>();
      if (route == '/overview') {
        shell.go(AppTab.overview);
        _navigatorKeys[AppTab.overview]!.currentState?.popUntil(
          (r) => r.isFirst,
        );
        return;
      }
      if (route != AppRoutes.followUps &&
          route != AppRoutes.projects &&
          route != AppRoutes.quoteEditor) {
        return;
      }
      final tab = shell.state;
      _navigatorKeys[tab]!.currentState?.pushNamed(route);
    });
  }

  static Widget _rootOf(AppTab tab) => switch (tab) {
    AppTab.overview => const DashboardScreen(),
    AppTab.customers => const CustomersScreen(),
    AppTab.quotes => const QuotesScreen(),
    AppTab.payments => const PaymentsScreen(),
  };

  /// Android back: pop the tab's navigator, else go to Overview, else exit.
  void _handleBack() {
    final shell = context.read<ShellCubit>();
    final navigator = _navigatorKeys[shell.state]!.currentState!;
    if (navigator.canPop()) {
      navigator.maybePop();
    } else if (shell.state != AppTab.overview) {
      shell.go(AppTab.overview);
    } else {
      SystemNavigator.pop();
    }
  }

  /// Opens the settings inside the visible tab, like every other sheet.
  void _openSettings() {
    if (_settingsOpen) return;
    final tab = context.read<ShellCubit>().state;
    _settingsOpen = true;
    _settingsTab = tab;
    unawaited(_presentSettings(tab));
  }

  Future<void> _presentSettings(AppTab tab) async {
    try {
      await showSettingsSheet(_navigatorKeys[tab]!.currentContext!);
    } finally {
      _settingsOpen = false;
      _settingsTab = null;
    }
  }

  /// Tapping the selected tab again returns to its first screen.
  void _select(AppTab tab) {
    final shell = context.read<ShellCubit>();
    if (_settingsOpen) {
      final settingsTab = _settingsTab!;
      final navigator = _navigatorKeys[settingsTab]!.currentState!;
      if (tab == shell.state) {
        navigator.popUntil((route) => route.isFirst);
      } else {
        navigator.maybePop();
        shell.go(tab);
      }
      return;
    }
    if (tab == shell.state) {
      _navigatorKeys[tab]!.currentState!.popUntil((route) => route.isFirst);
    } else {
      shell.go(tab);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final overlay = isLight
        ? SystemUiOverlayStyle.dark
        : SystemUiOverlayStyle.light;

    return PushMessageListener(
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _handleBack();
        },
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: overlay.copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: colors.navBar,
          ),
          child: BlocConsumer<ShellCubit, AppTab>(
            // A hidden tab must not keep the keyboard open.
            listener: (_, _) => FocusManager.instance.primaryFocus?.unfocus(),
            builder: (context, current) => Scaffold(
              body: Column(
                children: [
                  ProfferHeader(onSettings: _openSettings),
                  Expanded(
                    child: Builder(
                      // The header already covers the status bar.
                      builder: (context) => MediaQuery.removePadding(
                        context: context,
                        removeTop: true,
                        // Only the shell's PopScope decides what back does, so
                        // the tab navigators must not report to the system.
                        child: NotificationListener<NavigationNotification>(
                          onNotification: (_) => true,
                          child: IndexedStack(
                            index: current.index,
                            sizing: StackFit.expand,
                            children: [
                              for (final tab in AppTab.values)
                                Navigator(
                                  key: _navigatorKeys[tab],
                                  onGenerateRoute: (settings) =>
                                      AppRoutes.onGenerateRoute(
                                        settings,
                                        root: _rootOf(tab),
                                      ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              bottomNavigationBar: _BottomBar(
                current: current,
                onSelected: _select,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.current, required this.onSelected});

  final AppTab current;
  final ValueChanged<AppTab> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.navBar,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.border)),
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              for (final tab in AppTab.values)
                Expanded(
                  child: _BottomBarItem(
                    tab: tab,
                    selected: tab == current,
                    onTap: () => onSelected(tab),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomBarItem extends StatelessWidget {
  const _BottomBarItem({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final AppTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final (label, icon) = switch (tab) {
      AppTab.overview => (l10n.sectionOverview, AppIcons.home),
      AppTab.customers => (l10n.sectionCustomers, AppIcons.users),
      AppTab.quotes => (l10n.sectionQuotes, AppIcons.document),
      AppTab.payments => (l10n.sectionPayments, AppIcons.card),
    };

    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? colors.accent : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadius.button),
                ),
                child: AppIcon(
                  icon,
                  size: 22,
                  color: selected ? colors.onAccent : colors.textMuted,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  letterSpacing: 0,
                  color: selected ? colors.text : colors.textMuted,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
