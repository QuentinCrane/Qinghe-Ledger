part of '../analytics_page.dart';

class _StructureSection extends StatelessWidget {
  const _StructureSection({required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final activeCategories = snapshot.categories
        .where((item) => item.amount > 0)
        .toList(growable: false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnalyticsSurfaceCard(
          radius: 18,
          padding: const EdgeInsets.fromLTRB(12, 11, 12, 8),
          onTap: () => _openAnalyticsDetail(
            context,
            snapshot.period,
            AnalyticsDetailKind.categories,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '消费结构',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 2),
              Text(
                '本期净支出',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
              DonutBreakdownChart(
                items: activeCategories,
                height: 236,
              ),
            ],
          ),
        ),
        _AnalysisSectionHeader(
          title: '资金去向',
          note: '单位：元',
          action: '详情',
          onAction: () => _openAnalyticsDetail(
            context,
            snapshot.period,
            AnalyticsDetailKind.cashFlow,
          ),
        ),
        _MoneyFlowCard(snapshot: snapshot),
        const _AnalysisSectionHeader(title: '值得关注'),
        if (snapshot.insights.isEmpty)
          const AnalyticsConclusionCard(
            title: '暂无需要重点关注的项目',
            message: '继续记录流水，系统会在数据充足后提示值得复核的变化。',
            color: AnalyticsPalette.positive,
          )
        else
          _InsightCard(
            insight: snapshot.insights.first,
            period: snapshot.period,
            values: snapshot.series
                .map((point) => point.expense)
                .toList(growable: false),
          ),
      ],
    );
  }
}

class _CategoryRankRow extends StatelessWidget {
  const _CategoryRankRow({
    required this.rank,
    required this.item,
    required this.color,
    required this.onTap,
  });

  final int rank;
  final CategoryAnalytics item;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final rate = item.changeRate;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: .13),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$rank',
                    style: TextStyle(color: color, fontWeight: FontWeight.w700),
                  ),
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
                              item.name,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                          Text(
                            moneyText(item.amount),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${item.count}笔 · 笔均 ${moneyText(item.average)}',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ),
                          Text(
                            rate == null
                                ? '新增'
                                : '${rate >= 0 ? '+' : ''}${(rate * 100).toStringAsFixed(0)}%',
                            style: TextStyle(
                              color: rate != null && rate > 0
                                  ? AnalyticsPalette.expense
                                  : AnalyticsPalette.positive,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: item.share.clamp(0.0, 1.0).toDouble(),
                minHeight: 7,
                color: color,
                backgroundColor: color.withValues(alpha: .10),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WalletBalanceList extends StatelessWidget {
  const _WalletBalanceList({required this.wallets});

  final List<WalletAnalytics> wallets;

  @override
  Widget build(BuildContext context) {
    if (wallets.isEmpty) return const Text('暂无钱包数据。');
    final positiveTotal = wallets
        .where((wallet) => wallet.balance > 0)
        .fold<int>(0, (sum, wallet) => sum + wallet.balance);
    return Column(
      children: wallets.map((wallet) {
        final color = Color(wallet.color);
        final share = positiveTotal <= 0 || wallet.balance <= 0
            ? 0.0
            : wallet.balance / positiveTotal;
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 11,
                    height: 11,
                    decoration:
                        BoxDecoration(color: color, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      wallet.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(
                    moneyText(wallet.balance),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: share.clamp(0.0, 1.0).toDouble(),
                  minHeight: 7,
                  color: color,
                  backgroundColor: color.withValues(alpha: .10),
                ),
              ),
            ],
          ),
        );
      }).toList(growable: false),
    );
  }
}

class _BudgetSection extends StatelessWidget {
  const _BudgetSection({required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader('预算进度与预测',
            action: '详情',
            onAction: () => _openAnalyticsDetail(
                context, snapshot.period, AnalyticsDetailKind.budgets)),
        if (snapshot.budgets.isEmpty)
          const GlassPanel(
            child: Text('当前周期没有覆盖中的活动预算。'),
          )
        else
          Column(
            children: snapshot.budgets
                .map(
                  (row) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _BudgetPaceCard(row: row),
                  ),
                )
                .toList(growable: false),
          ),
        SectionHeader('报销 / 退款扣回',
            action: '详情',
            onAction: () => _openAnalyticsDetail(
                context, snapshot.period, AnalyticsDetailKind.reimbursements)),
        _ReimbursementPanel(snapshot: snapshot),
        SectionHeader('储蓄目标',
            action: '详情',
            onAction: () => _openAnalyticsDetail(
                context, snapshot.period, AnalyticsDetailKind.goals)),
        if (store.goals.isEmpty)
          const GlassPanel(child: Text('尚未设置储蓄目标。'))
        else
          GlassPanel(
            child: Column(
              children: store.goals
                  .take(6)
                  .map((goal) => _GoalAnalysisRow(goal: goal))
                  .toList(growable: false),
            ),
          ),
      ],
    );
  }
}

class _BudgetPaceCard extends StatelessWidget {
  const _BudgetPaceCard({required this.row});

  final BudgetAnalytics row;

  @override
  Widget build(BuildContext context) {
    final risk = row.isOverBudget || row.isForecastOverBudget;
    final color = row.isOverBudget
        ? AnalyticsPalette.expense
        : row.isForecastOverBudget
            ? AnalyticsPalette.warning
            : AnalyticsPalette.positive;
    return GlassPanel(
      radius: 22,
      blur: 14,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row.budget.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${_shortDate(row.budget.start)} — ${_shortDate(row.budget.end)}',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  row.isOverBudget
                      ? '已超支'
                      : row.isForecastOverBudget
                          ? '预测超支'
                          : '节奏正常',
                  style: TextStyle(
                      color: color, fontWeight: FontWeight.w700, fontSize: 11),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _BudgetNumber(
                  label: '已使用',
                  value: moneyText(row.spent),
                ),
              ),
              Expanded(
                child: _BudgetNumber(
                  label: '剩余',
                  value: moneyText(row.remaining),
                  color: row.remaining < 0 ? AnalyticsPalette.expense : null,
                ),
              ),
              Expanded(
                child: _BudgetNumber(
                  label: '期末预测',
                  value: moneyText(row.forecast),
                  color: risk ? color : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _LabeledProgress(
            label: '预算使用',
            value: row.spentRatio,
            trailing: '${(row.spentRatio * 100).toStringAsFixed(0)}%',
            color: color,
          ),
          const SizedBox(height: 10),
          _LabeledProgress(
            label: '时间进度',
            value: row.elapsedRatio,
            trailing: '${(row.elapsedRatio * 100).toStringAsFixed(0)}%',
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 10),
          _LabeledProgress(
            label: '小项分配',
            value: row.allocationRatio,
            trailing: '${(row.allocationRatio * 100).toStringAsFixed(0)}%',
            color: AnalyticsPalette.income,
          ),
          const SizedBox(height: 12),
          Text(
            risk
                ? '当前花费速度高于预算允许速度。预测值按照已过时间线性外推，仅用于提醒。'
                : '预算使用速度没有超过时间进度，当前节奏相对安全。',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _BudgetNumber extends StatelessWidget {
  const _BudgetNumber({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelSmall),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _LabeledProgress extends StatelessWidget {
  const _LabeledProgress({
    required this.label,
    required this.value,
    required this.trailing,
    required this.color,
  });

  final String label;
  final double value;
  final String trailing;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
                child: Text(label,
                    style: Theme.of(context).textTheme.labelMedium)),
            Text(trailing, style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: value.clamp(0.0, 1.0).toDouble(),
            minHeight: 8,
            color: color,
            backgroundColor: color.withValues(alpha: .11),
          ),
        ),
      ],
    );
  }
}

class _ReimbursementPanel extends StatelessWidget {
  const _ReimbursementPanel({required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final declared = snapshot.reimbursed + snapshot.pendingReimbursement;
    final ratio = declared <= 0 ? 0.0 : snapshot.reimbursed / declared;
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor:
                    AnalyticsPalette.reimbursement.withValues(alpha: .13),
                child: const Icon(
                  QingheIcons.request_quote_outlined,
                  color: AnalyticsPalette.reimbursement,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '本期报销 / 退款扣回进度',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      declared <= 0
                          ? '本期没有声明报销款'
                          : '已回收 ${moneyText(snapshot.reimbursed)}，待回收 ${moneyText(snapshot.pendingReimbursement)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Text(
                declared <= 0 ? '—' : '${(ratio * 100).toStringAsFixed(0)}%',
                style:
                    const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: ratio.clamp(0.0, 1.0).toDouble(),
              minHeight: 10,
              color: AnalyticsPalette.reimbursement,
              backgroundColor:
                  AnalyticsPalette.reimbursement.withValues(alpha: .11),
            ),
          ),
          if (snapshot.pendingReimbursement > 0) ...[
            const SizedBox(height: 12),
            Text(
              '待报销款到账后，会增加目标钱包余额，同时降低对应支出的预算净占用。',
              style:
                  Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.4),
            ),
          ],
        ],
      ),
    );
  }
}

class _GoalAnalysisRow extends StatelessWidget {
  const _GoalAnalysisRow({required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final currentAmount = store.goalCurrentAmount(goal);
    final ratio =
        goal.targetAmount <= 0 ? 0.0 : currentAmount / goal.targetAmount;
    final color = Color(goal.color);
    final remaining = max(0, goal.targetAmount - currentAmount);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: color.withValues(alpha: .13),
                child: Icon(QingheIcons.savings_outlined, color: color),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(goal.name,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(
                      '还差 ${moneyText(remaining)}${goal.deadline == null ? '' : ' · 截止 ${_shortDate(goal.deadline!)}'}',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
              Text('${(ratio * 100).clamp(0, 999).toStringAsFixed(0)}%'),
            ],
          ),
          const SizedBox(height: 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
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

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

Color _toneColor(InsightTone tone) {
  switch (tone) {
    case InsightTone.positive:
      return AnalyticsPalette.positive;
    case InsightTone.neutral:
      return const Color(0xFF64849B);
    case InsightTone.warning:
      return AnalyticsPalette.warning;
    case InsightTone.danger:
      return AnalyticsPalette.expense;
  }
}

String _volatilityDescription(double value) {
  if (value < .8) return '每日支出较均匀';
  if (value < 1.5) return '存在少量高峰，但整体可控';
  if (value < 2.2) return '支出集中在部分日期';
  return '少数日期贡献了大部分支出';
}

String _shortDate(DateTime value) =>
    '${value.year}.${value.month.toString().padLeft(2, '0')}.${value.day.toString().padLeft(2, '0')}';

String _percent(double value) => '${(value * 100).toStringAsFixed(1)}%';
