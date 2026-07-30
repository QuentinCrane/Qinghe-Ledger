part of '../analytics_page.dart';

class _ToolsSection extends StatelessWidget {
  const _ToolsSection({required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final positive = snapshot.cashFlow >= 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _AnalyticsWorkbenchHero(
          snapshot: snapshot,
          goalCount: store.goals.length,
          onOpenWorkbench: () => Navigator.push(
            context,
            QinghePageRoute(
              builder: (_) => DeepDiveAnalyticsPage(
                initialStart: snapshot.period.start,
                initialEnd: snapshot.period.end,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        _AnalyticsToolGroup(
          title: '资金与计划',
          subtitle: '钱包、预算、结余与储蓄目标',
          children: [
            _AnalyticsToolTile(
              label: '钱包分析',
              value: '${snapshot.wallets.length} 个钱包',
              description: '查看钱包流向与当前余额',
              icon: QingheIcons.wallet,
              color: AnalyticsPalette.income,
              onTap: () => _openAnalyticsDetail(
                context,
                snapshot.period,
                AnalyticsDetailKind.wallets,
              ),
            ),
            _AnalyticsToolTile(
              label: '预算分析',
              value: '${snapshot.budgets.length} 个预算',
              description: '比较使用进度与期末预测',
              icon: QingheIcons.calculator,
              color: AnalyticsPalette.warning,
              onTap: () => _openAnalyticsDetail(
                context,
                snapshot.period,
                AnalyticsDetailKind.budgets,
              ),
            ),
            _AnalyticsToolTile(
              label: '结余能力',
              value: snapshot.savingsRateDisplay,
              description: '查看结余率与累计结余变化',
              icon: QingheIcons.savings,
              color: positive
                  ? AnalyticsPalette.positive
                  : AnalyticsPalette.expense,
              onTap: () => _openAnalyticsDetail(
                context,
                snapshot.period,
                AnalyticsDetailKind.savings,
              ),
            ),
            _AnalyticsToolTile(
              label: '储蓄目标',
              value: '${store.goals.length} 个目标',
              description: '跟踪目标金额与完成进度',
              icon: QingheIcons.target,
              color: AnalyticsPalette.positive,
              onTap: () => _openAnalyticsDetail(
                context,
                snapshot.period,
                AnalyticsDetailKind.goals,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _AnalyticsToolGroup(
          title: '消费与结构',
          subtitle: '节奏、日历、分类与现金流',
          children: [
            _AnalyticsToolTile(
              label: '消费节奏',
              value: moneyText(snapshot.averageDailyExpense),
              description: '日均支出、波动与星期偏好',
              icon: QingheIcons.gauge,
              color: AnalyticsPalette.expense,
              onTap: () => _openAnalyticsDetail(
                context,
                snapshot.period,
                AnalyticsDetailKind.pace,
              ),
            ),
            _AnalyticsToolTile(
              label: '支出日历',
              value: '${snapshot.noSpendDays} 天无支出',
              description: '查看热力日历与支出峰值',
              icon: QingheIcons.calendar,
              color: AnalyticsPalette.positive,
              onTap: () => _openAnalyticsDetail(
                context,
                snapshot.period,
                AnalyticsDetailKind.heatmap,
              ),
            ),
            _AnalyticsToolTile(
              label: '分类分析',
              value: '${snapshot.categories.length} 个分类',
              description: '查看消费结构与分类排行',
              icon: QingheIcons.category,
              color: AnalyticsPalette.income,
              onTap: () => _openAnalyticsDetail(
                context,
                snapshot.period,
                AnalyticsDetailKind.categories,
              ),
            ),
            _AnalyticsToolTile(
              label: '现金流详情',
              value:
                  '${positive ? '+' : '-'}${moneyText(snapshot.cashFlow.abs())}',
              description: '查看现金流桥与累计变化',
              icon: QingheIcons.transfer,
              color: positive
                  ? AnalyticsPalette.positive
                  : AnalyticsPalette.expense,
              onTap: () => _openAnalyticsDetail(
                context,
                snapshot.period,
                AnalyticsDetailKind.cashFlow,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _AnalyticsToolGroup(
          title: '风险与行动',
          subtitle: '报销、洞察与趋势复盘',
          children: [
            _AnalyticsToolTile(
              label: '报销与退款',
              value: moneyText(snapshot.pendingReimbursement),
              description: '管理待报销与平台退款',
              icon: QingheIcons.repeat,
              color: AnalyticsPalette.reimbursement,
              onTap: () => _openAnalyticsDetail(
                context,
                snapshot.period,
                AnalyticsDetailKind.reimbursements,
              ),
            ),
            _AnalyticsToolTile(
              label: '自动洞察',
              value: '${snapshot.insights.length} 条',
              description: '从趋势、分类和预算生成提醒',
              icon: QingheIcons.lightbulb,
              color: AnalyticsPalette.warning,
              onTap: () => _openAnalyticsDetail(
                context,
                snapshot.period,
                AnalyticsDetailKind.insights,
              ),
            ),
            _AnalyticsToolTile(
              label: '收支趋势',
              value: '${snapshot.transactionCount} 笔流水',
              description: '复盘收入、支出与关键节点',
              icon: QingheIcons.trend,
              color: AnalyticsPalette.income,
              onTap: () => _openAnalyticsDetail(
                context,
                snapshot.period,
                AnalyticsDetailKind.trend,
              ),
            ),
            _AnalyticsToolTile(
              label: '高级工作台',
              value: '多维筛选',
              description: '按钱包、分类、标签和来源诊断',
              icon: QingheIcons.data_exploration_rounded,
              color: Theme.of(context).colorScheme.primary,
              onTap: () => Navigator.push(
                context,
                QinghePageRoute(
                  builder: (_) => DeepDiveAnalyticsPage(
                    initialStart: snapshot.period.start,
                    initialEnd: snapshot.period.end,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _AnalyticsWorkbenchHero extends StatelessWidget {
  const _AnalyticsWorkbenchHero({
    required this.snapshot,
    required this.goalCount,
    required this.onOpenWorkbench,
  });

  final AnalyticsSnapshot snapshot;
  final int goalCount;
  final VoidCallback onOpenWorkbench;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final positive = snapshot.cashFlow >= 0;
    final cashColor =
        positive ? AnalyticsPalette.positive : AnalyticsPalette.expense;
    return AnalyticsSurfaceCard(
      radius: 20,
      padding: const EdgeInsets.fromLTRB(15, 14, 15, 14),
      backgroundColor: Color.alphaBlend(
        scheme.primary.withValues(alpha: .045),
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
                  color: scheme.primary.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  QingheIcons.data_exploration_rounded,
                  color: scheme.primary,
                  size: 23,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '分析中心',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '从总览进入专项分析，再用高级工作台完成多维诊断',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontSize: 12,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _WorkbenchMetric(
                  label: '净现金流',
                  value:
                      '${positive ? '+' : '-'}${moneyText(snapshot.cashFlow.abs())}',
                  color: cashColor,
                ),
              ),
              const _WorkbenchMetricDivider(),
              Expanded(
                child: _WorkbenchMetric(
                  label: '健康分',
                  value: '${snapshot.healthScore}',
                  color: scheme.primary,
                ),
              ),
              const _WorkbenchMetricDivider(),
              Expanded(
                child: _WorkbenchMetric(
                  label: '待报销',
                  value: moneyText(snapshot.pendingReimbursement),
                  color: AnalyticsPalette.reimbursement,
                ),
              ),
              const _WorkbenchMetricDivider(),
              Expanded(
                child: _WorkbenchMetric(
                  label: '储蓄目标',
                  value: '$goalCount 个',
                  color: AnalyticsPalette.positive,
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onOpenWorkbench,
              icon: const Icon(QingheIcons.tune_rounded, size: 18),
              label: const Text('进入高级分析工作台'),
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkbenchMetricDivider extends StatelessWidget {
  const _WorkbenchMetricDivider();

  @override
  Widget build(BuildContext context) => Container(
        width: 1,
        height: 38,
        color: Theme.of(context)
            .colorScheme
            .outlineVariant
            .withValues(alpha: .55),
      );
}

class _WorkbenchMetric extends StatelessWidget {
  const _WorkbenchMetric({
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
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: Column(
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 10.8,
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: TextStyle(
                color: color,
                fontSize: 14.5,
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

class _AnalyticsToolGroup extends StatelessWidget {
  const _AnalyticsToolGroup({
    required this.title,
    required this.subtitle,
    required this.children,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 0, 2, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontSize: 11.5,
                      ),
                ),
              ),
            ],
          ),
        ),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.42,
          children: children,
        ),
      ],
    );
  }
}

class _AnalyticsToolTile extends StatelessWidget {
  const _AnalyticsToolTile({
    required this.label,
    required this.value,
    required this.description,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final String value;
  final String description;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: Color.alphaBlend(
        color.withValues(alpha: .04),
        scheme.surfaceContainerLowest,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(17),
        side: BorderSide(color: color.withValues(alpha: .16)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 11, 11, 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(icon, size: 20, color: color),
                  ),
                  const Spacer(),
                  Icon(
                    QingheIcons.chevron_right,
                    size: 16,
                    color: scheme.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14.2,
                  height: 1,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: color,
                  fontSize: 12.4,
                  height: 1,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 5),
              Text(
                description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontSize: 10.8,
                  height: 1.25,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
