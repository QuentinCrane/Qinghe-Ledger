import 'package:flutter/material.dart';

import '../core/qinghe_icons.dart';
import '../state/ledger_scope.dart';
import 'analytics/analytics_page.dart';
import 'budgets/budgets_page.dart';
import 'home/home_page.dart';
import 'settings/settings_page.dart';
import 'transactions/entry_editor.dart';
import 'transactions/transactions_page.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final List<Widget?> _loadedPages = <Widget?>[
    const HomePage(),
    null,
    null,
    null,
    null,
  ];

  Widget _pageAt(int index) {
    return _loadedPages[index] ??= switch (index) {
      1 => const TransactionsPage(),
      2 => const BudgetsPage(),
      3 => const AnalyticsPage(),
      4 => const SettingsPage(),
      _ => const HomePage(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    _pageAt(store.selectedTab);

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBody: true,
      body: IndexedStack(
        index: store.selectedTab,
        children: List<Widget>.generate(
          _loadedPages.length,
          (index) => _loadedPages[index] ?? const SizedBox.shrink(),
          growable: false,
        ),
      ),
      floatingActionButton: store.selectedTab == 4
          ? null
          : FloatingActionButton(
              heroTag: 'quick-add',
              tooltip: '快速记账',
              onPressed: () {
                Navigator.push<void>(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const EntryEditorPage(),
                  ),
                );
              },
              child: const Icon(QingheIcons.add, size: 27),
            ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      bottomNavigationBar: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface.withValues(alpha: .96),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: Theme.of(context)
                  .colorScheme
                  .outlineVariant
                  .withValues(alpha: .55),
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: NavigationBar(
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
    );
  }
}
