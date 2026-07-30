import 'package:flutter/material.dart';

import '../core/qinghe_icons.dart';
import '../core/qinghe_motion.dart';
import '../state/ledger_scope.dart';
import '../widgets/qinghe_widgets.dart';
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

class _AppShellState extends State<AppShell>
    with SingleTickerProviderStateMixin {
  static const pages = <Widget>[
    HomePage(),
    TransactionsPage(),
    BudgetsPage(),
    AnalyticsPage(),
    SettingsPage(),
  ];

  late final AnimationController _tabController;
  int _currentIndex = 0;
  int _previousIndex = 0;
  bool _initialized = false;
  bool _transitionScheduled = false;

  @override
  void initState() {
    super.initState();
    _tabController = AnimationController(
      vsync: this,
      duration: QingheMotion.section,
      value: 1,
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() => _previousIndex = _currentIndex);
        }
      });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final store = LedgerScope.of(context);
    final selected = store.selectedTab;
    final disabled = QingheMotion.disabled(
      context,
      appReducedMotion: store.reducedMotion,
    );
    _tabController.duration = disabled ? Duration.zero : QingheMotion.section;

    if (!_initialized) {
      _initialized = true;
      _currentIndex = selected;
      _previousIndex = selected;
      _tabController.value = 1;
      return;
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _scheduleTabTransition(int nextIndex) {
    if (_transitionScheduled || nextIndex == _currentIndex) return;
    _transitionScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _transitionScheduled = false;
      if (!mounted || nextIndex == _currentIndex) return;
      setState(() {
        _previousIndex = _currentIndex;
        _currentIndex = nextIndex;
      });
      _tabController.forward(from: 0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    _scheduleTabTransition(store.selectedTab);
    final scheme = Theme.of(context).colorScheme;

    return AmbientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: true,
        body: AnimatedBuilder(
          animation: _tabController,
          builder: (context, _) {
            final eased = QingheMotion.enter.transform(_tabController.value);
            return Stack(
              fit: StackFit.expand,
              children: List.generate(pages.length, (index) {
                final isCurrent = index == _currentIndex;
                final isPrevious = index == _previousIndex &&
                    _previousIndex != _currentIndex &&
                    _tabController.isAnimating;
                final visible = isCurrent || isPrevious;
                final opacity = isCurrent
                    ? eased
                    : isPrevious
                        ? 1 - eased
                        : 0.0;
                final dy = isCurrent
                    ? QingheMotion.lerp(4, 0, eased)
                    : isPrevious
                        ? QingheMotion.lerp(0, -1.5, eased)
                        : 0.0;

                return Offstage(
                  offstage: !visible,
                  child: TickerMode(
                    enabled: visible,
                    child: IgnorePointer(
                      ignoring: !isCurrent || _tabController.isAnimating,
                      child: Opacity(
                        opacity: opacity.clamp(0.0, 1.0).toDouble(),
                        child: Transform.translate(
                          offset: Offset(0, dy),
                          child: RepaintBoundary(child: pages[index]),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            );
          },
        ),
        floatingActionButton: AnimatedSwitcher(
          duration: QingheMotion.resolve(
            context,
            QingheMotion.small,
            appReducedMotion: store.reducedMotion,
          ),
          switchInCurve: QingheMotion.enter,
          switchOutCurve: QingheMotion.exit,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: ScaleTransition(
              scale: Tween<double>(begin: .9, end: 1).animate(animation),
              child: child,
            ),
          ),
          child: store.selectedTab == 0 || store.selectedTab == 1
              ? FloatingActionButton(
                  key: const ValueKey('quickAdd'),
                  heroTag: 'quick-add',
                  onPressed: () {
                    Navigator.push<void>(
                      context,
                      QinghePageRoute(
                        builder: (context) => const EntryEditorPage(),
                      ),
                    );
                  },
                  child: const Icon(QingheIcons.add, size: 24),
                )
              : const SizedBox.shrink(key: ValueKey('noQuickAdd')),
        ),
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
