part of '../analytics_detail_page.dart';

class _PremiumBudgetView extends StatelessWidget {
  const _PremiumBudgetView({required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final riskCount = snapshot.budgets
        .where((row) => row.isOverBudget || row.isForecastOverBudget)
        .length;
    final allocated = snapshot.budgets.fold<int>(
      0,
      (sum, row) => sum + row.budget.totalAmount,
    );
    final spent = snapshot.budgets.fold<int>(0, (sum, row) => sum + row.spent);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PremiumBudgetSummaryCard(
          period: snapshot.period.label,
          allocated: allocated,
          spent: spent,
          riskCount: riskCount,
        ),
        const _PremiumSectionTitle(title: '预算进度与预测'),
        if (snapshot.budgets.isEmpty)
          const EmptyState(
            icon: QingheIcons.calculator,
            title: '暂无活动预算',
            message: '创建预算后，这里会对比实际进度、时间进度和预计期末消耗。',
          )
        else
          Column(
            children: [
              for (final row in snapshot.budgets)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _PremiumBudgetCard(row: row),
                ),
            ],
          ),
      ],
    );
  }
}


class _PremiumBudgetSummaryCard extends StatelessWidget {
  const _PremiumBudgetSummaryCard({
    required this.period,
    required this.allocated,
    required this.spent,
    required this.riskCount,
  });

  final String period;
  final int allocated;
  final int spent;
  final int riskCount;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final remaining = max(0, allocated - spent);
    final ratio = allocated <= 0 ? 0.0 : spent / allocated;
    final color = riskCount == 0
        ? AnalyticsPalette.positive
        : AnalyticsPalette.warning;
    return AnalyticsSurfaceCard(
      radius: 18,
      padding: const EdgeInsets.fromLTRB(13, 12, 13, 12),
      backgroundColor: Color.alphaBlend(
        color.withValues(alpha: .04),
        scheme.surfaceContainerLowest,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(QingheIcons.calculator, color: color, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '预算进度与预测',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      period,
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .10),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  riskCount == 0 ? '整体可控' : '$riskCount 项需关注',
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _PremiumBudgetSummaryMetric(
                  label: '预算总额',
                  value: moneyText(allocated),
                  color: scheme.onSurface,
                ),
              ),
              Expanded(
                child: _PremiumBudgetSummaryMetric(
                  label: '已使用',
                  value: moneyText(spent),
                  color: AnalyticsPalette.expense,
                ),
              ),
              Expanded(
                child: _PremiumBudgetSummaryMetric(
                  label: '剩余可用',
                  value: moneyText(remaining),
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: ratio.clamp(0.0, 1.0).toDouble(),
              minHeight: 8,
              color: color,
              backgroundColor: color.withValues(alpha: .11),
            ),
          ),
        ],
      ),
    );
  }
}

class _PremiumBudgetSummaryMetric extends StatelessWidget {
  const _PremiumBudgetSummaryMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 15,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PremiumBudgetCard extends StatelessWidget {
  const _PremiumBudgetCard({required this.row});

  final BudgetAnalytics row;

  @override
  Widget build(BuildContext context) {
    final over = row.isOverBudget;
    final forecastRisk = row.isForecastOverBudget;
    final color = over
        ? AnalyticsPalette.expense
        : forecastRisk
            ? AnalyticsPalette.warning
            : AnalyticsPalette.positive;
    final status = over
        ? '已超支'
        : forecastRisk
            ? '可能超支'
            : '安全';
    return AnalyticsSurfaceCard(
      radius: 17,
      padding: const EdgeInsets.fromLTRB(11, 10, 11, 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .12),
                  shape: BoxShape.circle,
                ),
                child: Icon(QingheIcons.calculator, size: 19, color: color),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row.budget.name,
                      style: const TextStyle(
                        fontSize: 14.5,
                        height: 1,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '预算 ${moneyText(row.budget.totalAmount)}',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 11.5,
                        height: 1,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .10),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: color.withValues(alpha: .22)),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    color: color,
                    fontSize: 11.5,
                    height: 1,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(
                child: _PremiumBudgetNumber(
                  label: '已用',
                  value: '${(row.spentRatio * 100).toStringAsFixed(0)}%',
                ),
              ),
              Expanded(
                child: _PremiumBudgetNumber(
                  label: '时间进度',
                  value: '${(row.elapsedRatio * 100).toStringAsFixed(0)}%',
                ),
              ),
              Expanded(
                child: _PremiumBudgetNumber(
                  label: '预计期末',
                  value: moneyText(row.forecast),
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          LayoutBuilder(
            builder: (context, constraints) {
              final marker =
                  (row.elapsedRatio.clamp(0.0, 1.0) * constraints.maxWidth)
                      .toDouble();
              return Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      minHeight: 7,
                      value: row.spentRatio.clamp(0.0, 1.5).toDouble() / 1.5,
                      color: color,
                      backgroundColor: color.withValues(alpha: .10),
                    ),
                  ),
                  Positioned(
                    left: marker,
                    top: 0,
                    child: Container(
                      width: 1,
                      height: 7,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              Text(
                '0%',
                style: Theme.of(context).textTheme.labelSmall,
              ),
              const Spacer(),
              Text(
                '100%',
                style: Theme.of(context).textTheme.labelSmall,
              ),
              const Spacer(),
              Text(
                '150%',
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PremiumBudgetNumber extends StatelessWidget {
  const _PremiumBudgetNumber({
    required this.label,
    required this.value,
    this.color,
  });

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 11.5,
            height: 1,
          ),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 15.5,
              height: 1,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

class _PremiumReimbursementView extends StatelessWidget {
  const _PremiumReimbursementView({
    required this.snapshot,
    required this.store,
  });

  final AnalyticsSnapshot snapshot;
  final dynamic store;

  @override
  Widget build(BuildContext context) {
    final pending = (store.pendingReimbursements as List<LedgerEntry>)
        .toList(growable: false)
      ..sort((a, b) => a.date.compareTo(b.date));
    final refunds = (store.entries as List<LedgerEntry>)
        .where(
          (entry) =>
              entry.isRefund &&
              !entry.date.isBefore(snapshot.period.start) &&
              !entry.date.isAfter(snapshot.period.end),
        )
        .fold<int>(0, (sum, entry) => sum + entry.amount);
    final aging = _premiumReimbursementAging(pending);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnalyticsSurfaceCard(
          radius: 17,
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 11),
          child: Row(
            children: [
              Expanded(
                child: _PremiumSummaryColumn(
                  label: '已扣回',
                  value: moneyText(snapshot.reimbursed),
                  icon: QingheIcons.checks,
                  color: AnalyticsPalette.positive,
                ),
              ),
              const _PremiumSummaryDivider(),
              Expanded(
                child: _PremiumSummaryColumn(
                  label: '待报销',
                  value: moneyText(snapshot.pendingReimbursement),
                  icon: QingheIcons.report,
                  color: AnalyticsPalette.warning,
                ),
              ),
              const _PremiumSummaryDivider(),
              Expanded(
                child: _PremiumSummaryColumn(
                  label: '平台退款',
                  value: moneyText(refunds),
                  icon: QingheIcons.repeat,
                  color: AnalyticsPalette.income,
                ),
              ),
            ],
          ),
        ),
        const _PremiumSectionTitle(title: '待报销流水'),
        if (pending.isEmpty)
          const EmptyState(
            icon: QingheIcons.check,
            title: '没有待报销流水',
            message: '当前所有报销项目都已处理。',
          )
        else
          AnalyticsSurfaceCard(
            radius: 17,
            padding: const EdgeInsets.fromLTRB(9, 3, 9, 3),
            child: Column(
              children: [
                for (final entry in pending.take(8))
                  _PremiumReimbursementRow(entry: entry, store: store),
              ],
            ),
          ),
        const _PremiumSectionTitle(title: '账龄分布'),
        Row(
          children: [
            for (var index = 0; index < aging.length; index++) ...[
              Expanded(
                child: _PremiumAgingCell(
                  label: aging[index].label,
                  amount: aging[index].amount,
                  share: aging[index].share,
                  color: aging[index].color,
                ),
              ),
              if (index < aging.length - 1) const SizedBox(width: 5),
            ],
          ],
        ),
        const SizedBox(height: 9),
        _PremiumNotice(
          title: pending.isEmpty ? '报销状态良好' : '及时处理高账龄项目',
          message: pending.isEmpty
              ? '当前没有积压的待报销流水。'
              : '待报销金额不会计入普通收入，完成报销后会从支出负担中扣回。',
          color: pending.isEmpty
              ? AnalyticsPalette.positive
              : AnalyticsPalette.warning,
        ),
      ],
    );
  }
}

class _PremiumSummaryColumn extends StatelessWidget {
  const _PremiumSummaryColumn({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 10.4,
            height: 1,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 15,
              height: 1,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(height: 7),
        Icon(icon, color: color, size: 18),
      ],
    );
  }
}

class _PremiumSummaryDivider extends StatelessWidget {
  const _PremiumSummaryDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 48,
      color: Theme.of(context).colorScheme.outlineVariant,
    );
  }
}

class _PremiumReimbursementRow extends StatelessWidget {
  const _PremiumReimbursementRow({required this.entry, required this.store});

  final LedgerEntry entry;
  final dynamic store;

  @override
  Widget build(BuildContext context) {
    final category = store.categoryById(entry.categoryId)?.name ?? '未分类';
    final expected = max(
      0,
      entry.reimbursementExpected > 0
          ? entry.reimbursementExpected - entry.reimbursedAmount
          : entry.amount - entry.reimbursedAmount,
    );
    final age = max(0, DateTime.now().difference(entry.date).inDays);
    final color = age >= 30
        ? AnalyticsPalette.expense
        : age >= 15
            ? AnalyticsPalette.warning
            : AnalyticsPalette.positive;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .10),
              shape: BoxShape.circle,
            ),
            child: Icon(QingheIcons.report, size: 15, color: color),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.description.trim().isEmpty
                      ? category
                      : entry.description.trim(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    height: 1,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$category · ${entry.date.year}/${entry.date.month.toString().padLeft(2, '0')}/${entry.date.day.toString().padLeft(2, '0')}',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 10.5,
                    height: 1,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '$age天',
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            moneyText(expected),
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _PremiumAgingData {
  const _PremiumAgingData({
    required this.label,
    required this.amount,
    required this.share,
    required this.color,
  });

  final String label;
  final int amount;
  final double share;
  final Color color;
}

List<_PremiumAgingData> _premiumReimbursementAging(
  List<LedgerEntry> pending,
) {
  final amounts = List<int>.filled(4, 0);
  for (final entry in pending) {
    final age = max(0, DateTime.now().difference(entry.date).inDays);
    final amount = max(
      0,
      entry.reimbursementExpected > 0
          ? entry.reimbursementExpected - entry.reimbursedAmount
          : entry.amount - entry.reimbursedAmount,
    );
    final index = age <= 7
        ? 0
        : age <= 15
            ? 1
            : age <= 30
                ? 2
                : 3;
    amounts[index] += amount;
  }
  final total = max(1, amounts.fold<int>(0, (sum, value) => sum + value));
  const labels = ['0–7 天', '8–15 天', '16–30 天', '30 天以上'];
  const colors = [
    AnalyticsPalette.positive,
    AnalyticsPalette.warning,
    AnalyticsPalette.expense,
    Color(0xFF777777),
  ];
  return List.generate(
    4,
    (index) => _PremiumAgingData(
      label: labels[index],
      amount: amounts[index],
      share: amounts[index] / total,
      color: colors[index],
    ),
  );
}

class _PremiumAgingCell extends StatelessWidget {
  const _PremiumAgingCell({
    required this.label,
    required this.amount,
    required this.share,
    required this.color,
  });

  final String label;
  final int amount;
  final double share;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(5, 8, 5, 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .055),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: .16)),
      ),
      child: Column(
        children: [
          Text(
            label,
            maxLines: 1,
            style: TextStyle(
              color: color,
              fontSize: 10.5,
              height: 1,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              moneyText(amount),
              style: TextStyle(
                color: color,
                fontSize: 11.4,
                height: 1,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            '${(share * 100).toStringAsFixed(1)}%',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 10.5,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _PremiumGoalsView extends StatelessWidget {
  const _PremiumGoalsView({required this.snapshot, required this.goals});

  final AnalyticsSnapshot snapshot;
  final List<Goal> goals;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnalyticsSurfaceCard(
          radius: 17,
          padding: const EdgeInsets.fromLTRB(12, 11, 10, 11),
          backgroundColor: Color.alphaBlend(
            AnalyticsPalette.positive.withValues(alpha: .06),
            Theme.of(context).colorScheme.surfaceContainerLowest,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          QingheIcons.leaf,
                          size: 16,
                          color: AnalyticsPalette.positive,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '本月可用于目标结余',
                          style: TextStyle(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                            fontSize: 12.2,
                            height: 1,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 9),
                    Text(
                      '${snapshot.cashFlow >= 0 ? '+' : '-'}${moneyText(snapshot.cashFlow.abs())}',
                      style: TextStyle(
                        color: snapshot.cashFlow >= 0
                            ? AnalyticsPalette.positive
                            : AnalyticsPalette.expense,
                        fontSize: 25,
                        height: 1,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -.7,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      snapshot.period.label,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 10.3,
                        height: 1,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 76,
                height: 76,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AnalyticsPalette.positive.withValues(alpha: .09),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  QingheIcons.savings,
                  size: 36,
                  color: AnalyticsPalette.positive,
                ),
              ),
            ],
          ),
        ),
        const _PremiumSectionTitle(title: '我的目标'),
        if (goals.isEmpty)
          const EmptyState(
            icon: QingheIcons.target,
            title: '尚未设置储蓄目标',
            message: '可以从首页快捷入口创建旅行基金、备用金或设备更新目标。',
          )
        else
          Column(
            children: [
              for (final goal in goals)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _PremiumGoalCard(goal: goal),
                ),
            ],
          ),
      ],
    );
  }
}

class _PremiumGoalCard extends StatelessWidget {
  const _PremiumGoalCard({required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context) {
    final color = Color(goal.color);
    final ratio = goal.targetAmount <= 0
        ? 0.0
        : (goal.currentAmount / goal.targetAmount).clamp(0.0, 1.0).toDouble();
    final deadline = goal.deadline;
    final complete = ratio >= 1;
    return AnalyticsSurfaceCard(
      radius: 17,
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 9),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .11),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(QingheIcons.target, size: 22, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        goal.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14.2,
                          height: 1,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '${(ratio * 100).toStringAsFixed(0)}%',
                      style: TextStyle(
                        color: color,
                        fontSize: 16,
                        height: 1,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '目标 ${moneyText(goal.targetAmount)}',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 11.5,
                          height: 1,
                        ),
                      ),
                    ),
                    Text(
                      '已存 ${moneyText(goal.currentAmount)}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        height: 1,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 7,
                    color: color,
                    backgroundColor: color.withValues(alpha: .10),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        deadline == null
                            ? '未设置截止日期'
                            : '截止 ${deadline.year}.${deadline.month.toString().padLeft(2, '0')}',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 10.5,
                          height: 1,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: .09),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        complete
                            ? '已完成'
                            : ratio >= .8
                                ? '接近完成'
                                : '进度稳定',
                        style: TextStyle(
                          color: color,
                          fontSize: 10.5,
                          height: 1,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PremiumInsightsView extends StatelessWidget {
  const _PremiumInsightsView({required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final values = snapshot.series.map((point) => point.expense).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PremiumHero(
          eyebrow: '近周期自动洞察',
          amount: '${snapshot.insights.length} 条',
          period: snapshot.period.label,
          color: AnalyticsPalette.positive,
          icon: QingheIcons.lightbulb,
          subtitle: '由趋势、分类、预算和报销规则生成',
        ),
        const _PremiumSectionTitle(title: '自动洞察'),
        if (snapshot.insights.isEmpty)
          const EmptyState(
            icon: QingheIcons.lightbulb,
            title: '暂时没有明显洞察',
            message: '继续记录流水，或切换到更长的统计周期。',
          )
        else
          Column(
            children: [
              for (var index = 0; index < snapshot.insights.length; index++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _PremiumInsightCard(
                    insight: snapshot.insights[index],
                    values: values,
                    index: index,
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _PremiumInsightCard extends StatelessWidget {
  const _PremiumInsightCard({
    required this.insight,
    required this.values,
    required this.index,
  });

  final FinancialInsight insight;
  final List<int> values;
  final int index;

  @override
  Widget build(BuildContext context) {
    final color = switch (insight.tone) {
      InsightTone.positive => AnalyticsPalette.positive,
      InsightTone.neutral => AnalyticsPalette.income,
      InsightTone.warning => AnalyticsPalette.warning,
      InsightTone.danger => AnalyticsPalette.expense,
    };
    final icon = switch (insight.tone) {
      InsightTone.positive => QingheIcons.check,
      InsightTone.neutral => QingheIcons.lightbulb,
      InsightTone.warning => QingheIcons.warning,
      InsightTone.danger => QingheIcons.error,
    };
    final sparkValues = values.isEmpty
        ? const <int>[]
        : [
            for (var i = 0; i < values.length; i++)
              values[(i + index) % values.length],
          ];
    return AnalyticsSurfaceCard(
      radius: 17,
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .11),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  insight.title,
                  style: const TextStyle(
                    fontSize: 14.0,
                    height: 1.05,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  insight.detail,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 10.7,
                    height: 1.35,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 70,
            height: 44,
            child: CustomPaint(
              painter: _PremiumSparklinePainter(
                values: sparkValues,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PremiumSparklinePainter extends CustomPainter {
  const _PremiumSparklinePainter({required this.values, required this.color});

  final List<int> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final minValue = values.reduce(min).toDouble();
    final maxValue = values.reduce(max).toDouble();
    final span = max(1.0, maxValue - minValue);
    final path = Path();
    for (var index = 0; index < values.length; index++) {
      final x = index / (values.length - 1) * size.width;
      final y = size.height -
          4 -
          ((values[index] - minValue) / span) * (size.height - 8);
      if (index == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    final fill = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: .15),
            color.withValues(alpha: 0),
          ],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(covariant _PremiumSparklinePainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.color != color;
}
