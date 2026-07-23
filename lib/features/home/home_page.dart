import 'package:flutter/material.dart';
import 'package:liquid_glass_easy/liquid_glass_easy.dart';
import '../../core/qinghe_icons.dart';

import '../../models/entities.dart';
import '../../state/ledger_scope.dart';
import '../../widgets/qinghe_widgets.dart';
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
    final expense = store.expenseIn(start, end);
    final income = store.incomeIn(start, end);
    final recent = [...store.entries]
      ..sort((left, right) => right.date.compareTo(left.date));
    final activeBudgets = store.budgets
        .where((budget) => budget.status == BudgetStatus.active)
        .toList();

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          backgroundColor: Colors.transparent,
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
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
          sliver: SliverList(
            delegate: SliverChildListDelegate(
              [
                _BalanceHero(
                  balance: store.totalBalance,
                  expense: expense,
                  income: income,
                  useAdvancedGlass: !store.reducedMotion,
                  onAdd: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const EntryEditorPage(),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: StatCard(
                        label: '本月支出',
                        value: moneyText(expense),
                        icon: QingheIcons.north_east_rounded,
                        color: const Color(0xFFD95F59),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: StatCard(
                        label: '本月收入',
                        value: moneyText(income),
                        icon: QingheIcons.south_west_rounded,
                        color: const Color(0xFF287CC2),
                      ),
                    ),
                  ],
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
                          .take(6)
                          .map(
                            (entry) => EntryTile(
                              entry: entry,
                              categoryName:
                                  store.categoryById(entry.categoryId)?.name ??
                                      '未分类',
                              walletName:
                                  store.walletById(entry.walletId)?.name ??
                                      '未知钱包',
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      EntryEditorPage(existing: entry),
                                ),
                              ),
                              onDelete: () => store.deleteEntry(entry.id),
                            ),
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
  const _BudgetOverview({required this.budget, required this.spent});

  final Budget budget;
  final int spent;

  @override
  Widget build(BuildContext context) {
    final ratio = budget.totalAmount == 0 ? 0.0 : spent / budget.totalAmount;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassPanel(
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

class _BalanceHero extends StatelessWidget {
  const _BalanceHero({
    required this.balance,
    required this.expense,
    required this.income,
    required this.onAdd,
    required this.useAdvancedGlass,
  });

  final int balance;
  final int expense;
  final int income;
  final VoidCallback onAdd;
  final bool useAdvancedGlass;

  @override
  Widget build(BuildContext context) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('净资产余额', style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: 8),
        MoneyText(
          balance,
          style: Theme.of(context).textTheme.displaySmall?.copyWith(
                fontWeight: FontWeight.w900,
                letterSpacing: -1.5,
              ),
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(
              child: Text(
                '本月结余\n${moneyText(income - expense)}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  height: 1.5,
                ),
              ),
            ),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(QingheIcons.add_rounded),
              label: const Text('记一笔'),
            ),
          ],
        ),
      ],
    );

    if (!useAdvancedGlass) {
      return GlassPanel(
        radius: 30,
        padding: const EdgeInsets.all(22),
        child: content,
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width - 32;
        return SizedBox(
          height: 190,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(30),
            child: LiquidGlassView(
              pixelRatio: .65,
              useSync: false,
              realTimeCapture: true,
              backgroundWidget: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Theme.of(context).colorScheme.primaryContainer,
                      Theme.of(context).colorScheme.surfaceContainerHigh,
                    ],
                  ),
                ),
              ),
              children: [
                LiquidGlass(
                  width: width,
                  height: 190,
                  magnification: 1.01,
                  distortion: .06,
                  distortionWidth: 42,
                  color: Theme.of(context)
                      .colorScheme
                      .surface
                      .withValues(alpha: .10),
                  position: LiquidGlassAlignPosition(
                    alignment: Alignment.center,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: content,
                  ),
                ),
              ],
            ),
          ),
        );
      },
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
