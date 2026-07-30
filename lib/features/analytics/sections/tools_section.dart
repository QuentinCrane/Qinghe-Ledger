part of '../analytics_page.dart';

class _ToolsSection extends StatelessWidget {
  const _ToolsSection({required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _OverviewSectionHeader(
          title: '分析工作台',
          action: '高级筛选',
          onAction: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => DeepDiveAnalyticsPage(
                initialStart: snapshot.period.start,
                initialEnd: snapshot.period.end,
              ),
            ),
          ),
        ),
        AnalyticsSurfaceCard(
          radius: 18,
          padding: const EdgeInsets.all(9),
          child: GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.55,
            children: [
              _AnalyticsToolTile(
                label: '钱包分析',
                value: '${snapshot.wallets.length} 个钱包',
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
                icon: QingheIcons.calculator,
                color: AnalyticsPalette.warning,
                onTap: () => _openAnalyticsDetail(
                  context,
                  snapshot.period,
                  AnalyticsDetailKind.budgets,
                ),
              ),
              _AnalyticsToolTile(
                label: '报销退款',
                value: moneyText(snapshot.pendingReimbursement),
                icon: QingheIcons.repeat,
                color: AnalyticsPalette.reimbursement,
                onTap: () => _openAnalyticsDetail(
                  context,
                  snapshot.period,
                  AnalyticsDetailKind.reimbursements,
                ),
              ),
              _AnalyticsToolTile(
                label: '储蓄目标',
                value: '${store.goals.length} 个目标',
                icon: QingheIcons.target,
                color: AnalyticsPalette.positive,
                onTap: () => _openAnalyticsDetail(
                  context,
                  snapshot.period,
                  AnalyticsDetailKind.goals,
                ),
              ),
              _AnalyticsToolTile(
                label: '自动洞察',
                value: '${snapshot.insights.length} 条提醒',
                icon: QingheIcons.lightbulb,
                color: AnalyticsPalette.expense,
                onTap: () => _openAnalyticsDetail(
                  context,
                  snapshot.period,
                  AnalyticsDetailKind.insights,
                ),
              ),
              _AnalyticsToolTile(
                label: '消费日历',
                value: '${snapshot.noSpendDays} 天无支出',
                icon: QingheIcons.calendar,
                color: AnalyticsPalette.positive,
                onTap: () => _openAnalyticsDetail(
                  context,
                  snapshot.period,
                  AnalyticsDetailKind.heatmap,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _BudgetSection(snapshot: snapshot),
      ],
    );
  }
}

class _AnalyticsToolTile extends StatelessWidget {
  const _AnalyticsToolTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: Color.alphaBlend(
        color.withValues(alpha: .045),
        scheme.surfaceContainerLowest,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: BorderSide(color: color.withValues(alpha: .15)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 11, 11, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 23, color: color),
              ),
              const SizedBox(height: 9),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14.0,
                  height: 1,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontSize: 11.5,
                  height: 1,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
