import 'package:flutter/material.dart';
import '../../core/qinghe_icons.dart';
import '../../core/finance_calculations.dart';

import '../../models/entities.dart';
import '../../state/ledger_scope.dart';
import '../../widgets/qinghe_widgets.dart';
import '../analytics/analytics_detail_page.dart';
import '../analytics/analytics_engine.dart';
import '../goals/goals_page.dart';
import '../reports/reports_page.dart';
import '../transactions/entry_editor.dart';
import '../wallets/wallets_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final now = DateTime.now();
    final start = DateTime(now.year, now.month);
    final end = DateTime(now.year, now.month + 1)
        .subtract(const Duration(microseconds: 1));
    final totals = FinancialCalculations.periodTotals(
      store.entries.where(
        (entry) => !entry.date.isBefore(start) && !entry.date.isAfter(end),
      ),
    );
    final expense = totals.netExpense;
    final income = totals.ordinaryIncome;
    final cashFlow = totals.cashFlow;
    final recent = _latestEntries(store.entries, 3);
    final period = AnalyticsPeriod.fromAnchor(
      AnalyticsPeriodKind.month,
      now,
    );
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
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
          actions: [
            IconButton(
              tooltip: '钱包',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const WalletsPage()),
              ),
              icon: const Icon(QingheIcons.account_balance_wallet_outlined),
            ),
            IconButton(
              tooltip: '报告',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ReportsPage()),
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
                  onAdd: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const EntryEditorPage(),
                    ),
                  ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const WalletsPage()),
                  ),
                ),
                const SizedBox(height: 12),
                _MonthlyFlowStrip(
                  expense: expense,
                  income: income,
                  onExpenseTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AnalyticsDetailPage(
                        kind: AnalyticsDetailKind.expense,
                        period: period,
                      ),
                    ),
                  ),
                  onIncomeTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AnalyticsDetailPage(
                        kind: AnalyticsDetailKind.income,
                        period: period,
                      ),
                    ),
                  ),
                ),
                SectionHeader(
                  '预算进度',
                  action: activeBudgets.isEmpty ? null : '查看全部',
                  onAction: () => store.setTab(2),
                ),
                if (activeBudgets.isEmpty)
                  const GlassPanel(child: Text('暂时没有进行中的预算'))
                else
                  ...activeBudgets.take(2).map(
                    (budget) => _BudgetOverview(
                      budget: budget,
                      spent: store.spentForBudget(budget.id),
                      onTap: () => store.setTab(2),
                    ),
                  ),
                const SectionHeader('快捷入口'),
                Row(
                  children: [
                    Expanded(
                      child: _Shortcut(
                        icon: QingheIcons.savings_outlined,
                        label: '存钱目标',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const GoalsPage(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _Shortcut(
                        icon: QingheIcons.calendar_month_outlined,
                        label: '报告中心',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ReportsPage(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _Shortcut(
                        icon: QingheIcons.account_balance_wallet_outlined,
                        label: '钱包管理',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const WalletsPage(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                SectionHeader(
                  '最近流水',
                  action: recent.isEmpty ? null : '查看全部',
                  onAction: () => store.setTab(1),
                ),
                if (recent.isEmpty)
                  const GlassPanel(
                    child: EmptyState(
                      icon: QingheIcons.receipt_long_outlined,
                      title: '还没有流水',
                      message: '点击下方加号，记录第一笔收支。',
                    ),
                  )
                else
                  GlassPanel(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    child: Column(
                      children: recent
                          .map(
                            (entry) {
                              final category =
                                  store.categoryById(entry.categoryId);
                              return _HomeEntryRow(
                                entry: entry,
                                categoryName: category?.name ?? '未分类',
                                categoryIcon: category?.icon ?? 'category',
                                onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      EntryEditorPage(existing: entry),
                                ),
                                ),
                              );
                            },
                          )
                          .toList(),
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
                                MaterialPageRoute(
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
                    ?.copyWith(fontWeight: FontWeight.w900),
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
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                Text('${(ratio * 100).clamp(0, 999).toStringAsFixed(0)}%'),
              ],
            ),
            const SizedBox(height: 10),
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
    required this.onAdd,
    required this.onTap,
  });

  final int balance;
  final int expense;
  final int income;
  final int cashFlow;
  final VoidCallback onAdd;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return RepaintBoundary(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(28),
          child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: scheme.outlineVariant.withValues(alpha: .7)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: .025),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 34,
              height: 3,
              decoration: BoxDecoration(
                color: scheme.primary,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 14),
            Text('净资产余额', style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 6),
            MoneyText(
              balance,
              style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    letterSpacing: -.8,
                  ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '本月现金流  ${cashFlow >= 0 ? '+' : ''}${moneyText(cashFlow)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(QingheIcons.add_rounded, size: 18),
                  label: const Text('记一笔'),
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
    required this.onExpenseTap,
    required this.onIncomeTap,
  });

  final int expense;
  final int income;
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
              label: '本月净支出',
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
              label: '本月收入',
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
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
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
                    style: const TextStyle(fontWeight: FontWeight.w800),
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
              style: TextStyle(fontWeight: FontWeight.w900, color: color),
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
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
      child: Column(
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
