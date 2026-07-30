import 'dart:math';

import 'package:flutter/material.dart';
import '../../core/qinghe_icons.dart';

import '../../models/entities.dart';
import '../../state/ledger_scope.dart';
import '../../widgets/qinghe_widgets.dart';

import '../../core/qinghe_motion.dart';
class BudgetSettlementsPage extends StatelessWidget {
  const BudgetSettlementsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final settlements = [...store.budgetSettlements]
      ..sort((left, right) => right.settledAt.compareTo(left.settledAt));
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: const Text(
          '预算结算档案',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: settlements.isEmpty
          ? const EmptyState(
              icon: QingheIcons.inventory_2_outlined,
              title: '还没有结算档案',
              message: '在预算菜单中选择“结算并归档”，即可保存不可随预算卡片变化的复盘快照。',
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
              itemCount: settlements.length,
              itemBuilder: (context, index) {
                final settlement = settlements[index];
                final over = settlement.remaining < 0;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: GlassPanel(
                    onTap: () => Navigator.push(
                      context,
                      QinghePageRoute(
                        builder: (_) => BudgetSettlementDetailPage(
                          settlement: settlement,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: over
                              ? Theme.of(context).colorScheme.errorContainer
                              : Theme.of(context)
                                  .colorScheme
                                  .primaryContainer,
                          child: Icon(
                            over ? QingheIcons.warning_amber_rounded : QingheIcons.done_all,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                settlement.budgetName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Text(
                                '${_date(settlement.start)} 至 '
                                '${_date(settlement.end)} · '
                                '${settlement.transactionCount} 笔',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              moneyText(settlement.netSpent),
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              over
                                  ? '超支 ${moneyText(-settlement.remaining)}'
                                  : '结余 ${moneyText(settlement.remaining)}',
                              style: TextStyle(
                                color: over
                                    ? Theme.of(context).colorScheme.error
                                    : Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  static String _date(DateTime value) =>
      '${value.year}-${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
}

class BudgetSettlementDetailPage extends StatelessWidget {
  const BudgetSettlementDetailPage({
    super.key,
    required this.settlement,
  });

  final BudgetSettlement settlement;

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final categoryRows = settlement.categoryTotals.entries.toList()
      ..sort((left, right) => right.value.compareTo(left.value));
    final maxCategory = categoryRows.isEmpty
        ? 1
        : categoryRows.map((entry) => entry.value).reduce(max);
    final utilization = settlement.utilization;
    final over = utilization > 1;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: const Text('结算详情'),
        actions: [
          IconButton(
            tooltip: '删除档案',
            onPressed: () => _delete(context),
            icon: const Icon(QingheIcons.delete_outline),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
        children: [
          GlassPanel(
            radius: 30,
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 96,
                      height: 96,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CircularProgressIndicator(
                            value: utilization.clamp(0.0, 1.0),
                            strokeWidth: 10,
                            backgroundColor: Theme.of(context)
                                .colorScheme
                                .surfaceContainerHighest,
                            color: over
                                ? Theme.of(context).colorScheme.error
                                : Theme.of(context).colorScheme.primary,
                          ),
                          Text(
                            '${(utilization * 100).round()}%',
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 18,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            settlement.budgetName,
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '${_date(settlement.start)} 至 '
                            '${_date(settlement.end)}',
                          ),
                          const SizedBox(height: 12),
                          Text(
                            over
                                ? '最终超支 ${moneyText(-settlement.remaining)}'
                                : '最终结余 ${moneyText(settlement.remaining)}',
                            style: TextStyle(
                              color: over
                                  ? Theme.of(context).colorScheme.error
                                  : Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                ProgressBar(
                  value: utilization,
                  color: over ? Theme.of(context).colorScheme.error : null,
                ),
              ],
            ),
          ),
          const SectionHeader('结算口径'),
          GridView.count(
            crossAxisCount: 2,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.75,
            physics: const NeverScrollableScrollPhysics(),
            shrinkWrap: true,
            children: [
              StatCard(
                label: '预算总额',
                value: moneyText(settlement.totalAmount),
                icon: QingheIcons.account_balance_wallet_outlined,
              ),
              StatCard(
                label: '原始支出',
                value: moneyText(settlement.grossExpense),
                icon: QingheIcons.north_east_rounded,
                color: const Color(0xFFD95F59),
              ),
              StatCard(
                label: '报销扣回',
                value: moneyText(settlement.reimbursedAmount),
                icon: QingheIcons.request_quote_outlined,
                color: const Color(0xFF287CC2),
              ),
              StatCard(
                label: '净消耗',
                value: moneyText(settlement.netSpent),
                icon: QingheIcons.calculate_outlined,
                color: over ? Theme.of(context).colorScheme.error : null,
              ),
            ],
          ),
          const SectionHeader('分类构成'),
          if (categoryRows.isEmpty)
            const GlassPanel(child: Text('该预算周期没有关联支出。'))
          else
            GlassPanel(
              child: Column(
                children: categoryRows.map((row) {
                  final category = store.categoryById(row.key);
                  final ratio = maxCategory <= 0 ? 0.0 : row.value / maxCategory;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Icon(
                              iconFromName(category?.icon ?? 'category'),
                              size: 19,
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Text(category?.name ?? '未知分类'),
                            ),
                            Text(
                              moneyText(row.value),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 7),
                        ProgressBar(value: ratio),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          const SectionHeader('档案信息'),
          GlassPanel(
            child: Column(
              children: [
                _InfoLine(label: '关联流水', value: '${settlement.transactionCount} 笔'),
                _InfoLine(label: '结算时间', value: _dateTime(settlement.settledAt)),
                if (settlement.note.isNotEmpty)
                  _InfoLine(label: '复盘备注', value: settlement.note),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _delete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('删除结算档案？'),
        content: const Text('只删除结算快照，不会删除预算和流水。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await LedgerScope.read(context).deleteBudgetSettlement(settlement.id);
    if (context.mounted) Navigator.pop(context);
  }

  static String _date(DateTime value) =>
      '${value.year}-${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';

  static String _dateTime(DateTime value) =>
      '${_date(value)} ${value.hour.toString().padLeft(2, '0')}:'
      '${value.minute.toString().padLeft(2, '0')}';
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 82,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
