import 'package:flutter/material.dart';
import '../../core/qinghe_icons.dart';
import '../../core/qinghe_motion.dart';
import '../../core/finance_calculations.dart';

import '../../models/entities.dart';
import '../../state/ledger_scope.dart';
import '../../widgets/qinghe_widgets.dart';
import '../analytics/analytics_detail_page.dart';
import '../analytics/domain/analytics_engine.dart';
import '../goals/goals_page.dart';
import '../reports/reports_page.dart';
import '../transactions/entry_editor.dart';
import '../calendar/calendar_page.dart';
import '../import/statement_import_page.dart';
import '../import/statement_models.dart';
import '../settings/category_manager_page.dart';
import 'home_shortcuts_page.dart';
import '../wallets/wallets_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<String> shortcutIds = const [
    'goals',
    'reports',
    'wallets',
    'import',
    'calendar',
    'reimbursements',
  ];

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final now = DateTime.now();
    final period = AnalyticsPeriod.fromAnchor(
      AnalyticsPeriodKind.month,
      now,
      useCustomAccountingCalendar: store.useCustomAccountingCalendar,
      accountingCycleStartDay: store.accountingCycleStartDay,
      fiscalYearStartMonth: store.fiscalYearStartMonth,
    );
    final start = period.start;
    final end = period.end;
    final totals = FinancialCalculations.periodTotals(
      store.entries.where(
        (entry) => !entry.date.isBefore(start) && !entry.date.isAfter(end),
      ),
    );
    final expense = totals.netExpense;
    final income = totals.ordinaryIncome;
    final cashFlow = totals.cashFlow;
    final recent = _latestEntries(store.entries, 5);
    final activeBudgets = store.budgets
        .where((budget) => budget.status == BudgetStatus.active)
        .toList();

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          backgroundColor: Theme.of(context).colorScheme.surface,
          pinned: true,
          title: const Text(
            '青荷记账',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          actions: [
            IconButton(
              tooltip: '钱包',
              onPressed: () => Navigator.push(
                context,
                QinghePageRoute(builder: (_) => const WalletsPage()),
              ),
              icon: const Icon(QingheIcons.account_balance_wallet_outlined),
            ),
            IconButton(
              tooltip: '报告',
              onPressed: () => Navigator.push(
                context,
                QinghePageRoute(builder: (_) => const ReportsPage()),
              ),
              icon: const Icon(QingheIcons.assessment_outlined),
            ),
          ],
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 92),
          sliver: SliverList(
            delegate: SliverChildListDelegate(
              [
                _BalanceHero(
                  balance: store.totalBalance,
                  expense: expense,
                  income: income,
                  cashFlow: cashFlow,
                  periodName: store.useCustomAccountingCalendar ? '本期' : '本月',
                  onAdd: () => Navigator.push(
                    context,
                    QinghePageRoute(
                      builder: (_) => const EntryEditorPage(),
                    ),
                  ),
                  onTap: () => Navigator.push(
                    context,
                    QinghePageRoute(builder: (_) => const WalletsPage()),
                  ),
                ),
                const SizedBox(height: 12),
                _MonthlyFlowStrip(
                  expense: expense,
                  income: income,
                  periodName: store.useCustomAccountingCalendar ? '本期' : '本月',
                  onExpenseTap: () => Navigator.push(
                    context,
                    QinghePageRoute(
                      builder: (_) => AnalyticsDetailPage(
                        kind: AnalyticsDetailKind.expense,
                        period: period,
                      ),
                    ),
                  ),
                  onIncomeTap: () => Navigator.push(
                    context,
                    QinghePageRoute(
                      builder: (_) => AnalyticsDetailPage(
                        kind: AnalyticsDetailKind.income,
                        period: period,
                      ),
                    ),
                  ),
                ),
                QingheAnimatedPresence(
                  visible: activeBudgets.isNotEmpty,
                  appReducedMotion: store.reducedMotion,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SectionHeader(
                        '预算进度',
                        action: '查看全部',
                        onAction: () => store.setTab(2),
                      ),
                      ...activeBudgets.take(2).map(
                            (budget) => _BudgetOverview(
                              budget: budget,
                              spent: store.spentForBudget(budget.id),
                              onTap: () => store.setTab(2),
                            ),
                          ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '快捷入口',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                      InkWell(
                        onTap: () => _manageShortcuts(context),
                        borderRadius: BorderRadius.circular(999),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                          child: Text(
                            '管理',
                            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                  color: Theme.of(context).colorScheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                GridView.builder(
                  primary: false,
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    childAspectRatio: 1.28,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  itemCount: shortcutIds.length,
                  itemBuilder: (context, index) {
                    final item = _shortcutItem(shortcutIds[index]);
                    return _Shortcut(
                      icon: item.icon,
                      label: item.title,
                      subtitle: item.subtitle,
                      onTap: () => _openShortcut(context, item.id),
                    );
                  },
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 8, 4, 5),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '最近流水',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                      if (recent.isNotEmpty)
                        InkWell(
                          onTap: () => store.setTab(1),
                          borderRadius: BorderRadius.circular(999),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                            child: Text(
                              '查看全部',
                              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                    color: Theme.of(context).colorScheme.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                QingheSectionSwitcher(
                  appReducedMotion: store.reducedMotion,
                  animateSize: true,
                  child: KeyedSubtree(
                    key: ValueKey(
                      recent.isEmpty
                          ? 'recentEmpty'
                          : recent.map((entry) => entry.id).join('|'),
                    ),
                    child: recent.isEmpty
                        ? const GlassPanel(
                            child: EmptyState(
                              icon: QingheIcons.receipt_long_outlined,
                              title: '还没有流水',
                              message: '点击下方加号，记录第一笔收支。',
                            ),
                          )
                        : GlassPanel(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 6,
                            ),
                            child: Column(
                              children: recent.map((entry) {
                                final category =
                                    store.categoryById(entry.categoryId);
                                return _HomeEntryRow(
                                  entry: entry,
                                  categoryName: category?.name ?? '未分类',
                                  categoryIcon: category?.icon ?? 'category',
                                  onTap: () => Navigator.push(
                                    context,
                                    QinghePageRoute(
                                      builder: (_) =>
                                          EntryEditorPage(existing: entry),
                                    ),
                                  ),
                                );
                              }).toList(growable: false),
                            ),
                          ),
                  ),
                ),
                if (store.pendingReimbursements.isNotEmpty) ...[
                  const SectionHeader('待报销'),
                  GlassPanel(
                    child: Column(
                      children: store.pendingReimbursements
                          .take(3)
                          .map(
                            (entry) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const CircleAvatar(
                                child: Icon(QingheIcons.request_quote_outlined),
                              ),
                              onTap: () => Navigator.push(
                                context,
                                QinghePageRoute(
                                  builder: (_) => AnalyticsDetailPage(
                                    kind: AnalyticsDetailKind.reimbursements,
                                    period: period,
                                  ),
                                ),
                              ),
                              title: Text(
                                entry.description.isEmpty
                                    ? '待报销支出'
                                    : entry.description,
                              ),
                              subtitle: Text(
                                '剩余 ${moneyText(entry.reimbursementExpected - entry.reimbursedAmount)}',
                              ),
                              trailing: FilledButton.tonal(
                                onPressed: () =>
                                    _showReimburse(context, entry),
                                child: const Text('入账'),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  HomeShortcutItem _shortcutItem(String id) =>
      homeShortcutCatalog.firstWhere((item) => item.id == id);

  Future<void> _openAllShortcuts(BuildContext context) async {
    final id = await Navigator.push<String>(
      context,
      QinghePageRoute(builder: (_) => const HomeShortcutCatalogPage()),
    );
    if (id != null && context.mounted) {
      _openShortcut(context, id);
    }
  }

  Future<void> _manageShortcuts(BuildContext context) async {
    final result = await Navigator.push<List<String>>(
      context,
      QinghePageRoute(
        builder: (_) => HomeShortcutManagerPage(initialIds: shortcutIds),
      ),
    );
    if (result != null && mounted) {
      setState(() => shortcutIds = result);
    }
  }

  void _openShortcut(BuildContext context, String id) {
    final store = LedgerScope.read(context);
    switch (id) {
      case 'goals':
        Navigator.push(context, QinghePageRoute(builder: (_) => const GoalsPage()));
        break;
      case 'reports':
        Navigator.push(context, QinghePageRoute(builder: (_) => const ReportsPage()));
        break;
      case 'wallets':
        Navigator.push(context, QinghePageRoute(builder: (_) => const WalletsPage()));
        break;
      case 'import':
        Navigator.push(
          context,
          QinghePageRoute(
            builder: (_) => const StatementImportPage(
              initialSource: StatementSource.auto,
            ),
          ),
        );
        break;
      case 'calendar':
        Navigator.push(context, QinghePageRoute(builder: (_) => const CalendarPage()));
        break;
      case 'reimbursements':
        final now = DateTime.now();
        Navigator.push(
          context,
          QinghePageRoute(
            builder: (_) => AnalyticsDetailPage(
              kind: AnalyticsDetailKind.reimbursements,
              period: AnalyticsPeriod.fromAnchor(
                AnalyticsPeriodKind.month,
                now,
                useCustomAccountingCalendar:
                    store.useCustomAccountingCalendar,
                accountingCycleStartDay: store.accountingCycleStartDay,
                fiscalYearStartMonth: store.fiscalYearStartMonth,
              ),
            ),
          ),
        );
        break;
      case 'entry':
        Navigator.push(context, QinghePageRoute(builder: (_) => const EntryEditorPage()));
        break;
      case 'budgets':
        store.setTab(2);
        break;
      case 'analytics':
        store.setTab(3);
        break;
      case 'categories':
        Navigator.push(
          context,
          QinghePageRoute(builder: (_) => const CategoryManagerPage()),
        );
        break;
      case 'settings':
        store.setTab(4);
        break;
    }
  }

  Future<void> _showReimburse(
    BuildContext context,
    LedgerEntry entry,
  ) async {
    final store = LedgerScope.read(context);
    final remaining = entry.reimbursementExpected - entry.reimbursedAmount;
    final amountController = TextEditingController(
      text: (remaining / 100).toStringAsFixed(2),
    );
    var walletId = store.wallets.first.id;

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.viewInsetsOf(sheetContext).bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '报销入账',
                style: Theme.of(sheetContext)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: amountController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: '本次到账金额'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                borderRadius: BorderRadius.circular(18),
                initialValue: walletId,
                decoration: const InputDecoration(labelText: '入账钱包'),
                items: store.wallets
                    .map(
                      (wallet) => DropdownMenuItem(
                        value: wallet.id,
                        child: Text(wallet.name),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setSheetState(() => walletId = value);
                  }
                },
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(sheetContext, true),
                  child: const Text('确认入账'),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final amount = moneyFromYuan(amountController.text);
    amountController.dispose();
    if (confirmed == true && amount > 0) {
      await store.reimburse(entry.id, amount, walletId);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('报销已入账')),
        );
      }
    }
  }
}

class _BudgetOverview extends StatelessWidget {
  const _BudgetOverview({
    required this.budget,
    required this.spent,
    required this.onTap,
  });

  final Budget budget;
  final int spent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ratio = budget.totalAmount == 0 ? 0.0 : spent / budget.totalAmount;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassPanel(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    budget.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                Text('${(ratio * 100).clamp(0, 999).toStringAsFixed(0)}%'),
              ],
            ),
            const SizedBox(height: 7),
            ProgressBar(
              value: ratio,
              color: spent > budget.totalAmount
                  ? Theme.of(context).colorScheme.error
                  : null,
            ),
            const SizedBox(height: 8),
            Text(
              '${moneyText(spent)} / ${moneyText(budget.totalAmount)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

List<LedgerEntry> _latestEntries(List<LedgerEntry> entries, int limit) {
  final result = <LedgerEntry>[];
  for (final entry in entries) {
    var insertAt = result.indexWhere((item) => entry.date.isAfter(item.date));
    if (insertAt < 0) insertAt = result.length;
    if (insertAt < limit) {
      result.insert(insertAt, entry);
      if (result.length > limit) result.removeLast();
    } else if (result.length < limit) {
      result.add(entry);
    }
  }
  return result;
}

class _BalanceHero extends StatelessWidget {
  const _BalanceHero({
    required this.balance,
    required this.expense,
    required this.income,
    required this.cashFlow,
    required this.periodName,
    required this.onAdd,
    required this.onTap,
  });

  final int balance;
  final int expense;
  final int income;
  final int cashFlow;
  final String periodName;
  final VoidCallback onAdd;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final heroColor = scheme.primary;
    return RepaintBoundary(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Container(
            height: 154,
            padding: const EdgeInsets.fromLTRB(18, 16, 16, 14),
            decoration: BoxDecoration(
              color: heroColor,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: heroColor.withValues(alpha: .18),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Stack(
              children: [
                Positioned(
                  right: -8,
                  bottom: -20,
                  child: Icon(
                    QingheIcons.leaf,
                    size: 118,
                    color: Colors.white.withValues(alpha: .10),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '净资产余额',
                          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                color: Colors.white.withValues(alpha: .90),
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          QingheIcons.preview,
                          size: 16,
                          color: Colors.white.withValues(alpha: .82),
                        ),
                        const Spacer(),
                        const Icon(
                          QingheIcons.chevron_right,
                          size: 20,
                          color: Colors.white,
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    MoneyText(
                      balance,
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -.8,
                          ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${periodName}现金流  ${cashFlow >= 0 ? '+' : ''}${moneyText(cashFlow)}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .92),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    SizedBox(
                      height: 34,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          foregroundColor: heroColor,
                          backgroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                        ),
                        onPressed: onAdd,
                        icon: const Icon(QingheIcons.edit_note_rounded, size: 17),
                        label: const Text('记一笔'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MonthlyFlowStrip extends StatelessWidget {
  const _MonthlyFlowStrip({
    required this.expense,
    required this.income,
    required this.periodName,
    required this.onExpenseTap,
    required this.onIncomeTap,
  });

  final int expense;
  final int income;
  final String periodName;
  final VoidCallback onExpenseTap;
  final VoidCallback onIncomeTap;

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: _FlowInlineItem(
              icon: QingheIcons.expense,
              label: '${periodName}净支出',
              value: expense,
              color: const Color(0xFFD95F59),
              onTap: onExpenseTap,
            ),
          ),
          Container(
            width: 1,
            height: 36,
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
          Expanded(
            child: _FlowInlineItem(
              icon: QingheIcons.income,
              label: '${periodName}收入',
              value: income,
              color: const Color(0xFF287CC2),
              onTap: onIncomeTap,
            ),
          ),
        ],
      ),
    );
  }
}

class _FlowInlineItem extends StatelessWidget {
  const _FlowInlineItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final int value;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        child: Row(
          children: [
            AnimatedMetricIcon(icon: icon, size: 18, color: color),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: Theme.of(context).textTheme.labelSmall),
                  const SizedBox(height: 2),
                  Text(
                    moneyText(value),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: color,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(QingheIcons.chevron_right, size: 14),
          ],
        ),
      ),
    );
  }
}

class _HomeEntryRow extends StatelessWidget {
  const _HomeEntryRow({
    required this.entry,
    required this.categoryName,
    required this.categoryIcon,
    required this.onTap,
  });

  final LedgerEntry entry;
  final String categoryName;
  final String categoryIcon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final income = entry.type == EntryType.income;
    final color = income ? const Color(0xFF287CC2) : const Color(0xFFD95F59);
    final source = switch (entry.source) {
      'wechat' => '微信',
      'alipay' => '支付宝',
      _ => null,
    };
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        child: Row(
          children: [
            Icon(
              iconFromName(categoryIcon),
              size: 18,
              color: color,
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.description.isEmpty ? categoryName : entry.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    '${entry.date.month}/${entry.date.day}'
                    '${source == null ? '' : ' · $source'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${income ? '+' : '-'}${moneyText(entry.amount)}',
              style: TextStyle(fontWeight: FontWeight.w700, color: color),
            ),
          ],
        ),
      ),
    );
  }
}

class _Shortcut extends StatelessWidget {
  const _Shortcut({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 7, 8, 6),
          decoration: BoxDecoration(
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: .58),
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: .10),
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: Icon(icon, color: scheme.primary, size: 20),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.0),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontSize: 10.2,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
