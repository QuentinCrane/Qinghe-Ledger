import 'dart:math';

import 'package:flutter/material.dart';
import '../../core/qinghe_icons.dart';

import '../../models/entities.dart';
import '../../state/ledger_scope.dart';
import '../../widgets/qinghe_widgets.dart';
import '../analytics/analytics_charts.dart';
import '../budgets/budget_settlement_page.dart';
import 'report_composer_page.dart';
import 'report_detail_page.dart';
import 'report_reveal_page.dart';

import '../../core/qinghe_motion.dart';
enum _ReportFilter { all, month, quarter, year, custom }

enum _ReportSort { newest, oldest, health, cashFlow }

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  final TextEditingController searchController = TextEditingController();
  _ReportFilter filter = _ReportFilter.all;
  _ReportSort sort = _ReportSort.newest;

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final reports = _filteredReports(store.reports);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: const Text(
          '报告中心',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            tooltip: '对比两份报告',
            onPressed: store.reports.length < 2
                ? null
                : () => _chooseComparison(context, store.reports),
            icon: const Icon(QingheIcons.compare_arrows_rounded),
          ),
          IconButton(
            tooltip: '预算结算档案',
            onPressed: () => Navigator.push(
              context,
              QinghePageRoute(builder: (_) => const BudgetSettlementsPage()),
            ),
            icon: const Icon(QingheIcons.inventory_2_outlined),
          ),
          IconButton(
            tooltip: '生成报告',
            onPressed: () => _compose(context),
            icon: const Icon(QingheIcons.add_chart_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 120),
        children: [
          _ReportOverview(
            reports: store.reports,
            onCreate: () => _compose(context),
          ),
          const SizedBox(height: 14),
          _ReportToolbar(
            controller: searchController,
            filter: filter,
            sort: sort,
            onSearchChanged: (_) => setState(() {}),
            onFilterChanged: (value) => setState(() => filter = value),
            onSortChanged: (value) => setState(() => sort = value),
          ),
          const SizedBox(height: 14),
          if (reports.isEmpty)
            EmptyState(
              icon: QingheIcons.assessment_outlined,
              title: store.reports.isEmpty ? '还没有报告' : '没有匹配的报告',
              message: store.reports.isEmpty
                  ? '生成月度、季度、年度或自定义区间报告，冻结当时的趋势、分类与健康结论。'
                  : '调整搜索关键词或筛选类型。',
              action: store.reports.isEmpty ? '生成第一份报告' : null,
              onAction: store.reports.isEmpty ? () => _compose(context) : null,
            )
          else ...[
            Row(
              children: [
                Text(
                  '共 ${reports.length} 份',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const Spacer(),
                Text(
                  '报告为不可变快照',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...reports.map(
              (report) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _ReportCard(
                  report: report,
                  showHealthScore: store.showHealthScore,
                  onTap: () => _openDetail(context, report),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  List<ReportSnapshot> _filteredReports(List<ReportSnapshot> source) {
    final query = searchController.text.trim().toLowerCase();
    final result = source.where((report) {
      final matchesQuery = query.isEmpty ||
          report.title.toLowerCase().contains(query) ||
          (report.period ?? '').toLowerCase().contains(query) ||
          (report.extendedStats['note']?.toString().toLowerCase() ?? '')
              .contains(query);
      final matchesType = switch (filter) {
        _ReportFilter.all => true,
        _ReportFilter.month => report.reportType == 'month',
        _ReportFilter.quarter => report.reportType == 'quarter',
        _ReportFilter.year => report.reportType == 'year',
        _ReportFilter.custom => report.reportType == 'custom',
      };
      return matchesQuery && matchesType;
    }).toList();

    switch (sort) {
      case _ReportSort.newest:
        result.sort((a, b) => b.generatedAt.compareTo(a.generatedAt));
        break;
      case _ReportSort.oldest:
        result.sort((a, b) => a.generatedAt.compareTo(b.generatedAt));
        break;
      case _ReportSort.health:
        result.sort((a, b) => b.healthScore.compareTo(a.healthScore));
        break;
      case _ReportSort.cashFlow:
        result.sort((a, b) => b.cashFlow.compareTo(a.cashFlow));
        break;
    }
    return result;
  }

  Future<void> _compose(BuildContext context) async {
    final report = await Navigator.push<ReportSnapshot>(
      context,
      QinghePageRoute(builder: (_) => const ReportComposerPage()),
    );
    if (report != null && context.mounted) {
      await Navigator.push(
        context,
        QinghePageRoute(builder: (_) => ReportRevealPage(report: report)),
      );
    }
  }

  Future<void> _openDetail(
    BuildContext context,
    ReportSnapshot report,
  ) async {
    await Navigator.push(
      context,
      QinghePageRoute(builder: (_) => ReportDetailPage(report: report)),
    );
  }

  Future<void> _chooseComparison(
    BuildContext context,
    List<ReportSnapshot> reports,
  ) async {
    final ordered = [...reports]
      ..sort((a, b) => b.generatedAt.compareTo(a.generatedAt));
    var left = ordered.first;
    var right = ordered[1];
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('选择两份报告'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<ReportSnapshot>(
                borderRadius: BorderRadius.circular(18),
                value: left,
                isExpanded: true,
                decoration: const InputDecoration(labelText: '基准报告'),
                items: ordered
                    .map(
                      (report) => DropdownMenuItem(
                        value: report,
                        child: Text(
                          report.title,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setDialogState(() => left = value);
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<ReportSnapshot>(
                borderRadius: BorderRadius.circular(18),
                value: right,
                isExpanded: true,
                decoration: const InputDecoration(labelText: '对比报告'),
                items: ordered
                    .map(
                      (report) => DropdownMenuItem(
                        value: report,
                        child: Text(
                          report.title,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setDialogState(() => right = value);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: left.id == right.id
                  ? null
                  : () => Navigator.pop(dialogContext, true),
              child: const Text('开始对比'),
            ),
          ],
        ),
      ),
    );
    if (confirmed == true && context.mounted) {
      await Navigator.push(
        context,
        QinghePageRoute(
          builder: (_) => _ReportComparisonPage(left: left, right: right),
        ),
      );
    }
  }
}

class _ReportOverview extends StatelessWidget {
  const _ReportOverview({required this.reports, required this.onCreate});

  final List<ReportSnapshot> reports;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final averageHealth = reports.isEmpty
        ? 0
        : reports.fold<int>(0, (sum, item) => sum + item.healthScore) ~/
            reports.length;
    final positiveCount = reports.where((item) => item.cashFlow >= 0).length;
    final recent = reports.isEmpty
        ? null
        : ([...reports]..sort((a, b) => b.generatedAt.compareTo(a.generatedAt)))
            .first;

    return GlassPanel(
      radius: 30,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(child: Icon(QingheIcons.auto_graph_rounded)),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '财务报告档案库',
                      style: TextStyle(fontWeight: FontWeight.w900),
                    ),
                    Text('冻结周期结果，便于长期复盘和跨周期比较。'),
                  ],
                ),
              ),
              FilledButton(onPressed: onCreate, child: const Text('新建')),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 22,
            runSpacing: 12,
            children: [
              _OverviewMetric(label: '报告数量', value: '${reports.length}'),
              _OverviewMetric(label: '平均健康分', value: '$averageHealth'),
              _OverviewMetric(
                label: '正现金流周期',
                value: '$positiveCount',
              ),
              if (recent != null)
                _OverviewMetric(
                  label: '最近净支出',
                  value: moneyText(recent.netExpense),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OverviewMetric extends StatelessWidget {
  const _OverviewMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelSmall),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w900)),
      ],
    );
  }
}

class _ReportToolbar extends StatelessWidget {
  const _ReportToolbar({
    required this.controller,
    required this.filter,
    required this.sort,
    required this.onSearchChanged,
    required this.onFilterChanged,
    required this.onSortChanged,
  });

  final TextEditingController controller;
  final _ReportFilter filter;
  final _ReportSort sort;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<_ReportFilter> onFilterChanged;
  final ValueChanged<_ReportSort> onSortChanged;

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          TextField(
            controller: controller,
            onChanged: onSearchChanged,
            decoration: InputDecoration(
              hintText: '搜索标题、周期或备注',
              prefixIcon: const Icon(QingheIcons.search_rounded),
              suffixIcon: controller.text.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        controller.clear();
                        onSearchChanged('');
                      },
                      icon: const Icon(QingheIcons.clear_rounded),
                    ),
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final item in _ReportFilter.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(_filterLabel(item)),
                      selected: item == filter,
                      onSelected: (_) => onFilterChanged(item),
                    ),
                  ),
                const SizedBox(width: 4),
                PopupMenuButton<_ReportSort>(
                  initialValue: sort,
                  onSelected: onSortChanged,
                  itemBuilder: (_) => _ReportSort.values
                      .map(
                        (value) => PopupMenuItem(
                          value: value,
                          child: Text(_sortLabel(value)),
                        ),
                      )
                      .toList(),
                  child: Chip(
                    avatar: const Icon(QingheIcons.sort_rounded, size: 18),
                    label: Text(_sortLabel(sort)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({
    required this.report,
    required this.showHealthScore,
    required this.onTap,
  });

  final ReportSnapshot report;
  final bool showHealthScore;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final positive = report.cashFlow >= 0;
    final color =
        positive ? AnalyticsPalette.positive : AnalyticsPalette.expense;
    final note = report.extendedStats['note']?.toString().trim() ?? '';
    return GlassPanel(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .11),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  _typeLabel(report.reportType),
                  style: TextStyle(color: color, fontWeight: FontWeight.w800),
                ),
              ),
              const Spacer(),
              if (showHealthScore)
                Text(
                  '${report.healthScore}分',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
            ],
          ),
          if (store.reportIsStale(report)) ...[
            const SizedBox(height: 8),
            Text(
              '数据源已变化 · 请重新生成报告',
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            report.title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
          ),
          const SizedBox(height: 4),
          Text('${_date(report.start)} 至 ${_date(report.end)}'),
          if (note.isNotEmpty) ...[
            const SizedBox(height: 7),
            Text(
              note,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _CardMetric(
                  label: '净支出',
                  value: moneyText(report.netExpense),
                ),
              ),
              Expanded(
                child: _CardMetric(
                  label: positive ? '净现金流' : '现金流缺口',
                  value: moneyText(report.cashFlow.abs()),
                  valueColor: color,
                ),
              ),
              Expanded(
                child: _CardMetric(
                  label: '流水',
                  value: '${report.transactionCount}笔',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CardMetric extends StatelessWidget {
  const _CardMetric({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelSmall),
        Text(
          value,
          style: TextStyle(color: valueColor, fontWeight: FontWeight.w900),
        ),
      ],
    );
  }
}

class _ReportComparisonPage extends StatelessWidget {
  const _ReportComparisonPage({required this.left, required this.right});

  final ReportSnapshot left;
  final ReportSnapshot right;

  @override
  Widget build(BuildContext context) {
    final categories = <String>{
      ...left.categoryTotals.keys,
      ...right.categoryTotals.keys,
    }.map((id) {
      final store = LedgerScope.read(context);
      return _CategoryComparison(
        name: store.categoryById(id)?.name ?? '未知分类',
        left: left.categoryTotals[id] ?? 0,
        right: right.categoryTotals[id] ?? 0,
      );
    }).toList()
      ..sort((a, b) => b.right.compareTo(a.right));

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: const Text(
          '报告对比',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 120),
        children: [
          _ComparisonHeader(left: left, right: right),
          const SectionHeader('核心指标变化'),
          GlassPanel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _ComparisonMetric(
                  label: '净支出',
                  left: left.netExpense,
                  right: right.netExpense,
                  lowerIsBetter: true,
                ),
                _ComparisonMetric(
                  label: '收入',
                  left: left.totalIncome,
                  right: right.totalIncome,
                ),
                _ComparisonMetric(
                  label: '现金流',
                  left: left.cashFlow,
                  right: right.cashFlow,
                ),
                _ComparisonMetric(
                  label: '报销/退款扣回',
                  left: left.reimbursedAmount,
                  right: right.reimbursedAmount,
                ),
              ],
            ),
          ),
          const SectionHeader('健康表现'),
          GlassPanel(
            child: Column(
              children: [
                _ScoreCompare(
                  label: '健康分',
                  left: left.healthScore.toDouble(),
                  right: right.healthScore.toDouble(),
                  suffix: '分',
                ),
                const SizedBox(height: 16),
                _ScoreCompare(
                  label: '储蓄率',
                  left: left.savingsRate * 100,
                  right: right.savingsRate * 100,
                  suffix: '%',
                ),
              ],
            ),
          ),
          const SectionHeader('分类变化'),
          if (categories.isEmpty)
            const GlassPanel(child: Center(child: Text('两份报告均无分类支出')))
          else
            GlassPanel(
              padding: EdgeInsets.zero,
              child: Column(
                children: categories.take(12).map((item) {
                  final delta = item.right - item.left;
                  return ListTile(
                    title: Text(item.name),
                    subtitle: Text(
                      '${moneyText(item.left)} → ${moneyText(item.right)}',
                    ),
                    trailing: Text(
                      _signedMoney(delta),
                      style: TextStyle(
                        color: delta <= 0
                            ? AnalyticsPalette.positive
                            : AnalyticsPalette.expense,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }
}

class _ComparisonHeader extends StatelessWidget {
  const _ComparisonHeader({required this.left, required this.right});

  final ReportSnapshot left;
  final ReportSnapshot right;

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      radius: 28,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: _ReportName(report: left, label: '基准')),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 18),
            child: Icon(QingheIcons.arrow_forward_rounded),
          ),
          Expanded(child: _ReportName(report: right, label: '对比')),
        ],
      ),
    );
  }
}

class _ReportName extends StatelessWidget {
  const _ReportName({required this.report, required this.label});

  final ReportSnapshot report;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelSmall),
        const SizedBox(height: 4),
        Text(
          report.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 4),
        Text(_date(report.start), style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _ComparisonMetric extends StatelessWidget {
  const _ComparisonMetric({
    required this.label,
    required this.left,
    required this.right,
    this.lowerIsBetter = false,
  });

  final String label;
  final int left;
  final int right;
  final bool lowerIsBetter;

  @override
  Widget build(BuildContext context) {
    final delta = right - left;
    final favorable = lowerIsBetter ? delta <= 0 : delta >= 0;
    final color =
        favorable ? AnalyticsPalette.positive : AnalyticsPalette.expense;
    return ListTile(
      title: Text(label),
      subtitle: Text('${moneyText(left)} → ${moneyText(right)}'),
      trailing: Text(
        _signedMoney(delta),
        style: TextStyle(color: color, fontWeight: FontWeight.w900),
      ),
    );
  }
}

class _ScoreCompare extends StatelessWidget {
  const _ScoreCompare({
    required this.label,
    required this.left,
    required this.right,
    required this.suffix,
  });

  final String label;
  final double left;
  final double right;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    final maximum = max(100.0, max(left.abs(), right.abs()));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        Row(
          children: [
            SizedBox(
                width: 58, child: Text('${left.toStringAsFixed(1)}$suffix')),
            Expanded(
                child: ProgressBar(value: (left / maximum).clamp(0.0, 1.0))),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            SizedBox(
                width: 58, child: Text('${right.toStringAsFixed(1)}$suffix')),
            Expanded(
                child: ProgressBar(value: (right / maximum).clamp(0.0, 1.0))),
          ],
        ),
      ],
    );
  }
}

class _CategoryComparison {
  const _CategoryComparison(
      {required this.name, required this.left, required this.right});

  final String name;
  final int left;
  final int right;
}

String _filterLabel(_ReportFilter value) => switch (value) {
      _ReportFilter.all => '全部',
      _ReportFilter.month => '月度',
      _ReportFilter.quarter => '季度',
      _ReportFilter.year => '年度',
      _ReportFilter.custom => '自定义',
    };

String _sortLabel(_ReportSort value) => switch (value) {
      _ReportSort.newest => '最新生成',
      _ReportSort.oldest => '最早生成',
      _ReportSort.health => '健康分最高',
      _ReportSort.cashFlow => '现金流最高',
    };

String _typeLabel(String? value) => switch (value) {
      'month' => '月度',
      'quarter' => '季度',
      'year' => '年度',
      _ => '自定义',
    };

String _signedMoney(int value) => value > 0
    ? '+${moneyText(value)}'
    : value < 0
        ? '-${moneyText(value.abs())}'
        : moneyText(0);

String _date(DateTime value) =>
    '${value.year}-${value.month.toString().padLeft(2, '0')}-'
    '${value.day.toString().padLeft(2, '0')}';
