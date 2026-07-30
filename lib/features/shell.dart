import 'package:flutter/material.dart';

import '../core/qinghe_icons.dart';
import '../state/ledger_scope.dart';
import '../widgets/qinghe_widgets.dart';
import 'analytics/analytics_page.dart';
import 'budgets/budgets_page.dart';
import 'home/home_page.dart';
import 'settings/settings_page.dart';
import 'transactions/entry_editor.dart';
import 'transactions/transactions_page.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    const pages = <Widget>[
      HomePage(),
      TransactionsPage(),
      BudgetsPage(),
      AnalyticsPage(),
      SettingsPage(),
    ];
    final scheme = Theme.of(context).colorScheme;

    return AmbientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: true,
        body: IndexedStack(
          index: store.selectedTab,
          children: pages,
        ),
        floatingActionButton: store.selectedTab == 0 || store.selectedTab == 1
            ? FloatingActionButton(
                heroTag: 'quick-add',
                onPressed: () {
                  Navigator.push<void>(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const EntryEditorPage(),
                    ),
                  );
                },
                child: const Icon(QingheIcons.add, size: 24),
              )
            : null,
        floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
        bottomNavigationBar: SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(12, 0, 12, 10),
          child: Material(
            elevation: 10,
            shadowColor: Colors.black.withValues(alpha: .14),
            color: scheme.surface,
            clipBehavior: Clip.antiAlias,
            borderRadius: BorderRadius.circular(28),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: scheme.outlineVariant.withValues(alpha: .55),
                ),
              ),
              child: NavigationBar(
                height: 68,
                selectedIndex: store.selectedTab,
                onDestinationSelected: store.setTab,
                destinations: const [
                  NavigationDestination(
                    icon: Icon(QingheIcons.home),
                    selectedIcon: Icon(QingheIcons.homeSelected),
                    label: '首页',
                  ),
                  NavigationDestination(
                    icon: Icon(QingheIcons.transactions),
                    selectedIcon: Icon(QingheIcons.transactionsSelected),
                    label: '流水',
                  ),
                  NavigationDestination(
                    icon: Icon(QingheIcons.wallet),
                    selectedIcon: Icon(QingheIcons.walletSelected),
                    label: '预算',
                  ),
                  NavigationDestination(
                    icon: Icon(QingheIcons.analytics),
                    selectedIcon: Icon(QingheIcons.analyticsSelected),
                    label: '分析',
                  ),
                  NavigationDestination(
                    icon: Icon(QingheIcons.settings),
                    selectedIcon: Icon(QingheIcons.settingsSelected),
                    label: '设置',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
