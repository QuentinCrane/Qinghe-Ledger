import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/qinghe_icons.dart';

import '../../models/entities.dart';
import '../../state/ledger_scope.dart';
import '../../state/ledger_store.dart';
import '../../widgets/qinghe_widgets.dart';
import 'analytics_charts.dart';
import 'analytics_engine.dart';
import 'deep_dive_engine.dart';

enum DeepDiveSection { overview, behavior, risk, quality }

class DeepDiveAnalyticsPage extends StatefulWidget {
  const DeepDiveAnalyticsPage({
    super.key,
    this.initialStart,
    this.initialEnd,
    this.initialSection = DeepDiveSection.overview,
  });

  final DateTime? initialStart;
  final DateTime? initialEnd;
  final DeepDiveSection initialSection;

  @override
  State<DeepDiveAnalyticsPage> createState() => _DeepDiveAnalyticsPageState();
}

class _DeepDiveAnalyticsPageState extends State<DeepDiveAnalyticsPage> {
  late DateTime start;
  late DateTime end;
  final Set<String> walletIds = <String>{};
  final Set<String> categoryIds = <String>{};
  final Set<String> tags = <String>{};
  final Set<String> sourceIds = <String>{};
  bool useNetExpense = true;
  bool preferencesApplied = false;
  late DeepDiveSection section;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    start = widget.initialStart ?? DateTime(now.year, now.month - 2, 1);
    end = widget.initialEnd ??
        DateTime(now.year, now.month + 1)
            .subtract(const Duration(microseconds: 1));
    section = widget.initialSection;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (preferencesApplied) return;
    final store = LedgerScope.read(context);
    final now = DateTime.now();
    if (widget.initialStart == null && widget.initialEnd == null) {
      start = DateTime(now.year, now.month, now.day)
          .subtract(Duration(days: store.analyticsRangeDays - 1));
      end = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);
    }
    useNetExpense = store.analyticsUseNetExpense;
    preferencesApplied = true;
  }

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final filter = DeepDiveFilter(
      start: start,
      end: end,
      walletIds: walletIds,
      categoryIds: categoryIds,
      tags: tags,
      sourceIds: sourceIds,
      useNetExpense: useNetExpense,
    );
    final snapshot = DeepDiveEngine.build(
      filter: filter,
      entries: store.entries,
      categories: store.categories,
      wallets: store.wallets,
      budgets: store.budgets,
      budgetItems: store.budgetItems,
      reimbursementEvents: store.reimbursementEvents,
    );
    final allTags = store.entries
        .expand((entry) => entry.tags)
        .map((tag) => tag.trim())
        .where((tag) => tag.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    final allSources = store.entries
        .map((entry) => entry.source.trim().isEmpty ? 'manual' : entry.source)
        .toSet()
        .toList()
      ..sort();

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: const Text(
          '高级分析工作台',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            tooltip: '复制分析摘要',
            onPressed: () => _copySummary(context, snapshot),
            icon: const Icon(QingheIcons.content_copy_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
        children: [
          _FilterPanel(
            start: start,
            end: end,
            walletIds: walletIds,
            categoryIds: categoryIds,
            tags: tags,
            sourceIds: sourceIds,
            useNetExpense: useNetExpense,
            wallets: store.wallets,
            categories: store.categories,
            allTags: allTags,
            allSources: allSources,
            onStartChanged: (value) => setState(() => start = value),
            onEndChanged: (value) => setState(() => end = value),
            onWalletChanged: (id) => setState(() => _toggle(walletIds, id)),
            onCategoryChanged: (id) => setState(() => _toggle(categoryIds, id)),
            onTagChanged: (tag) => setState(() => _toggle(tags, tag)),
            onSourceChanged: (source) =>
                setState(() => _toggle(sourceIds, source)),
            onNetChanged: (value) => setState(() => useNetExpense = value),
            onReset: () {
              final now = DateTime.now();
              setState(() {
                start = DateTime(now.year, now.month - 2, 1);
                end = DateTime(now.year, now.month + 1)
                    .subtract(const Duration(microseconds: 1));
                walletIds.clear();
                categoryIds.clear();
                tags.clear();
                sourceIds.clear();
                useNetExpense = true;
              });
            },
          ),
          const SizedBox(height: 14),
          _DeepDiveHero(snapshot: snapshot),
          const SizedBox(height: 12),
          _SectionSelector(
            value: section,
            onChanged: (value) => setState(() => section = value),
          ),
          const SizedBox(height: 14),
          AnimatedSwitcher(
            duration: store.reducedMotion
                ? Duration.zero
                : const Duration(milliseconds: 280),
            child: KeyedSubtree(
              key: ValueKey(section),
              child: switch (section) {
                DeepDiveSection.overview => _OverviewSection(
                    snapshot: snapshot,
                    store: store,
                  ),
                DeepDiveSection.behavior => _BehaviorSection(
                    snapshot: snapshot,
                    store: store,
                  ),
                DeepDiveSection.risk => _RiskSection(
                    snapshot: snapshot,
                    store: store,
                  ),
                DeepDiveSection.quality => _QualitySection(
                    snapshot: snapshot,
                  ),
              },
            ),
          ),
        ],
      ),
    );
  }

  void _toggle(Set<String> values, String value) {
    if (!values.add(value)) values.remove(value);
  }

  Future<void> _copySummary(
    BuildContext context,
    DeepDiveSnapshot snapshot,
  ) async {
    final lines = <String>[
      '青荷记账高级分析摘要',
      '区间：${_date(snapshot.filter.start)} 至 ${_date(snapshot.filter.end)}',
      '统计口径：${snapshot.filter.useNetExpense ? '净支出（扣除报销）' : '原始支出'}',
      '收入：${moneyText(snapshot.income)}',
      '原始支出：${moneyText(snapshot.grossExpense)}',
      '报销扣回：${moneyText(snapshot.reimbursed)}',
      '净支出：${moneyText(snapshot.netExpense)}',
      '现金流：${moneyText(snapshot.cashFlow)}',
      '储蓄率：${snapshot.savingsRateDisplay}',
      '日均支出：${moneyText(snapshot.averageDailyExpense)}',
      '单笔中位数：${moneyText(snapshot.medianExpense)}',
      if (snapshot.categories.isNotEmpty)
        '最高分类：${snapshot.categories.first.label} ${moneyText(snapshot.categories.first.amount)}',
      if (snapshot.recurringPatterns.isNotEmpty)
        '主要重复消费：${snapshot.recurringPatterns.first.description}',
      if (snapshot.outliers.isNotEmpty) '异常大额流水：${snapshot.outliers.length} 笔',
      if (snapshot.pendingReimbursements.isNotEmpty)
        '待报销流水：${snapshot.pendingReimbursements.length} 笔',
    ];
    await Clipboard.setData(ClipboardData(text: lines.join('\n')));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('分析摘要已复制')),
      );
    }
  }
}

class _FilterPanel extends StatelessWidget {
  const _FilterPanel({
    required this.start,
    required this.end,
    required this.walletIds,
    required this.categoryIds,
    required this.tags,
    required this.sourceIds,
    required this.useNetExpense,
    required this.wallets,
    required this.categories,
    required this.allTags,
    required this.allSources,
    required this.onStartChanged,
    required this.onEndChanged,
    required this.onWalletChanged,
    required this.onCategoryChanged,
    required this.onTagChanged,
    required this.onSourceChanged,
    required this.onNetChanged,
    required this.onReset,
  });

  final DateTime start;
  final DateTime end;
  final Set<String> walletIds;
  final Set<String> categoryIds;
  final Set<String> tags;
  final Set<String> sourceIds;
  final bool useNetExpense;
  final List<Wallet> wallets;
  final List<Category> categories;
  final List<String> allTags;
  final List<String> allSources;
  final ValueChanged<DateTime> onStartChanged;
  final ValueChanged<DateTime> onEndChanged;
  final ValueChanged<String> onWalletChanged;
  final ValueChanged<String> onCategoryChanged;
  final ValueChanged<String> onTagChanged;
  final ValueChanged<String> onSourceChanged;
  final ValueChanged<bool> onNetChanged;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final selectedCount =
        walletIds.length + categoryIds.length + tags.length + sourceIds.length;
    final dateLabel = '${_date(start)} — ${_date(end)}';
    return GlassPanel(
      padding: EdgeInsets.zero,
      child: ExpansionTile(
        initiallyExpanded: false,
        tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        leading: const Icon(QingheIcons.tune_rounded, size: 20),
        title: const Text(
          '分析范围与口径',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        subtitle: Text(
          '$dateLabel · ${useNetExpense ? '净支出' : '原始支出'}'
          '${selectedCount == 0 ? '' : ' · $selectedCount 个筛选'}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            InfoIconButton(
              title: '分析范围与口径',
              message:
                  '日期决定分析区间；净支出会扣除报销和平台退款，原始支出保留消费发生时的完整金额。钱包、分类、标签与来源可以多选。',
              iconSize: 13,
            ),
            SizedBox(width: 6),
            Icon(QingheIcons.chevron_down, size: 16),
          ],
        ),
        children: [
          Row(
            children: [
              Expanded(
                child: _DateButton(
                  label: '开始',
                  value: start,
                  onChanged: onStartChanged,
                  firstDate: DateTime(2000),
                  lastDate: end,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _DateButton(
                  label: '结束',
                  value: end,
                  onChanged: onEndChanged,
                  firstDate: start,
                  lastDate: DateTime(2100),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              ActionChip(
                label: const Text('近30天'),
                onPressed: () {
                  final today = DateTime.now();
                  onEndChanged(DateTime(
                      today.year, today.month, today.day, 23, 59, 59, 999));
                  onStartChanged(DateTime(today.year, today.month, today.day)
                      .subtract(const Duration(days: 29)));
                },
              ),
              ActionChip(
                label: const Text('近3个月'),
                onPressed: () {
                  final today = DateTime.now();
                  onEndChanged(DateTime(
                      today.year, today.month, today.day, 23, 59, 59, 999));
                  onStartChanged(
                      DateTime(today.year, today.month - 3, today.day));
                },
              ),
              ActionChip(
                label: const Text('今年'),
                onPressed: () {
                  final today = DateTime.now();
                  onStartChanged(DateTime(today.year));
                  onEndChanged(DateTime(today.year, 12, 31, 23, 59, 59, 999));
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: true, label: Text('净支出')),
              ButtonSegment(value: false, label: Text('原始支出')),
            ],
            selected: {useNetExpense},
            onSelectionChanged: (values) => onNetChanged(values.first),
          ),
          const SizedBox(height: 12),
          _FilterWrap(
            title: '钱包',
            values: wallets.map((wallet) => (wallet.id, wallet.name)).toList(),
            selected: walletIds,
            onChanged: onWalletChanged,
          ),
          _FilterWrap(
            title: '分类',
            values: categories
                .map((category) => (category.id, category.name))
                .toList(),
            selected: categoryIds,
            onChanged: onCategoryChanged,
          ),
          _FilterWrap(
            title: '来源',
            values: allSources
                .map((source) => (source, _sourceLabel(source)))
                .toList(),
            selected: sourceIds,
            onChanged: onSourceChanged,
          ),
          _FilterWrap(
            title: '标签',
            values: allTags.map((tag) => (tag, tag)).toList(),
            selected: tags,
            onChanged: onTagChanged,
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: onReset,
              icon: const Icon(QingheIcons.restart_alt_rounded, size: 17),
              label: const Text('重置全部筛选'),
            ),
          ),
        ],
      ),
    );
  }

  static String _sourceLabel(String source) => switch (source) {
        'wechat' => '微信支付',
        'alipay' => '支付宝',
        'manual' => '手动记账',
        _ => source,
      };
}

class _DateButton extends StatelessWidget {
  const _DateButton({
    required this.label,
    required this.value,
    required this.onChanged,
    required this.firstDate,
    required this.lastDate,
  });

  final String label;
  final DateTime value;
  final ValueChanged<DateTime> onChanged;
  final DateTime firstDate;
  final DateTime lastDate;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: value,
          firstDate: firstDate,
          lastDate: lastDate,
        );
        if (picked != null) onChanged(picked);
      },
      style: OutlinedButton.styleFrom(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      child: Row(
        children: [
          const Icon(QingheIcons.calendar, size: 16),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _date(value),
                    maxLines: 1,
                    style: const TextStyle(fontWeight: FontWeight.w800),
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

class _FilterWrap extends StatelessWidget {
  const _FilterWrap({
    required this.title,
    required this.values,
    required this.selected,
    required this.onChanged,
  });

  final String title;
  final List<(String, String)> values;
  final Set<String> selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context)
                      .textTheme
                      .labelMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              if (selected.isNotEmpty)
                Text(
                  '${selected.length}项',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
            ],
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: values.map((value) {
                final isSelected = selected.contains(value.$1);
                return Padding(
                  padding: const EdgeInsets.only(right: 7),
                  child: FilterChip(
                    selected: isSelected,
                    showCheckmark: false,
                    label: Text(value.$2),
                    onSelected: (_) => onChanged(value.$1),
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

class _DeepDiveHero extends StatelessWidget {
  const _DeepDiveHero({required this.snapshot});

  final DeepDiveSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final positive = snapshot.cashFlow >= 0;
    final color =
        positive ? AnalyticsPalette.positive : AnalyticsPalette.expense;
    return GlassPanel(
      radius: 28,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  snapshot.filter.useNetExpense ? '净支出分析' : '原始支出分析',
                  style: TextStyle(color: color, fontWeight: FontWeight.w900),
                ),
              ),
              const Spacer(),
              Text(
                '${snapshot.transactionCount} 笔流水',
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            positive ? '区间净现金流' : '区间现金流缺口',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 3),
          MoneyText(
            snapshot.cashFlow.abs(),
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: color,
                ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 18,
            runSpacing: 10,
            children: [
              _InlineMetric(
                label: '收入',
                value: moneyText(snapshot.income),
              ),
              _InlineMetric(
                label: '净支出',
                value: moneyText(snapshot.netExpense),
              ),
              _InlineMetric(
                label: '报销扣回',
                value: moneyText(snapshot.reimbursed),
              ),
              _InlineMetric(
                label: '储蓄率',
                value: snapshot.savingsRateDisplay,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InlineMetric extends StatelessWidget {
  const _InlineMetric({required this.label, required this.value});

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

class _SectionSelector extends StatelessWidget {
  const _SectionSelector({required this.value, required this.onChanged});

  final DeepDiveSection value;
  final ValueChanged<DeepDiveSection> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<DeepDiveSection>(
      showSelectedIcon: false,
      segments: const [
        ButtonSegment(value: DeepDiveSection.overview, label: Text('总览')),
        ButtonSegment(value: DeepDiveSection.behavior, label: Text('行为')),
        ButtonSegment(value: DeepDiveSection.risk, label: Text('风险')),
        ButtonSegment(value: DeepDiveSection.quality, label: Text('质量')),
      ],
      selected: {value},
      onSelectionChanged: (values) => onChanged(values.first),
    );
  }
}

class _OverviewSection extends StatelessWidget {
  const _OverviewSection({required this.snapshot, required this.store});

  final DeepDiveSnapshot snapshot;
  final LedgerStore store;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GridView.count(
          crossAxisCount: 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.55,
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          children: [
            StatCard(
              label: '日均支出',
              value: moneyText(snapshot.averageDailyExpense),
              icon: QingheIcons.calendar_today_outlined,
            ),
            StatCard(
              label: '单笔中位数',
              value: moneyText(snapshot.medianExpense),
              icon: QingheIcons.balance_outlined,
            ),
            StatCard(
              label: '支出笔数',
              value: '${snapshot.expenseCount}',
              icon: QingheIcons.receipt_long_outlined,
              color: AnalyticsPalette.expense,
            ),
            StatCard(
              label: '波动系数',
              value: snapshot.volatility.toStringAsFixed(2),
              icon: QingheIcons.multiline_chart_rounded,
              color: AnalyticsPalette.warning,
            ),
          ],
        ),
        const SectionHeader('现金流桥'),
        GlassPanel(
          child: CashFlowBridgeChart(
            income: snapshot.income,
            expense: snapshot.grossExpense,
            reimbursed: snapshot.reimbursed,
          ),
        ),
        const SectionHeader('收支趋势'),
        GlassPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const CompactSectionTitle(
                title: '趋势曲线',
                infoTitle: '趋势聚合',
                infoMessage: '短区间按日展示，长区间自动按月聚合；拖动图表可以查看每个节点。',
              ),
              const SizedBox(height: 12),
              InteractiveTrendChart(series: snapshot.series, height: 270),
            ],
          ),
        ),
        const SectionHeader('分段现金流'),
        GlassPanel(
          child: CashFlowColumnChart(
            series: snapshot.series,
            height: 230,
          ),
        ),
        const SectionHeader('累计净现金流'),
        GlassPanel(
          child: CumulativeCashFlowChart(
            series: snapshot.series,
            height: 230,
          ),
        ),
        const SectionHeader('分类结构排行'),
        GlassPanel(
          child: RankedAmountBarChart(
            items: snapshot.categories
                .map(
                  (item) => RankedAmountDatum(
                    label: item.label,
                    amount: item.amount,
                    subtitle:
                        '${item.count} 笔${item.subtitle == null ? '' : ' · ${item.subtitle}'}',
                  ),
                )
                .toList(growable: false),
            emptyText: '当前筛选范围内暂无支出分类数据',
          ),
        ),
        const SectionHeader('钱包支出流向'),
        _NamedAmountList(
          items: snapshot.wallets,
          emptyText: '当前筛选范围内暂无钱包支出数据',
        ),
        const SectionHeader('流水来源构成'),
        _CompositionStrip(
          items: snapshot.sources,
          emptyText: '当前筛选范围内暂无来源数据',
        ),
        const SectionHeader('金额最高的流水'),
        _TopTransactions(
          entries: snapshot.entries
              .where((entry) => entry.type == EntryType.expense)
              .toList()
            ..sort((left, right) => right.amount.compareTo(left.amount)),
          categoryName: (id) => store.categoryById(id)?.name ?? '未知分类',
        ),
      ],
    );
  }
}

class _BehaviorSection extends StatelessWidget {
  const _BehaviorSection({required this.snapshot, required this.store});

  final DeepDiveSnapshot snapshot;
  final LedgerStore store;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader('每日收支柱状图'),
        GlassPanel(
          child: DailySpendingBarChart(
            days: _heatmapFromEntries(snapshot.entries),
            height: 210,
          ),
        ),
        const SectionHeader('星期分布'),
        _DistributionColumns(items: snapshot.weekdays),
        const SectionHeader('时段分布'),
        _DistributionCard(items: snapshot.dayParts),
        const SectionHeader('标签交叉分析'),
        Text(
          '标签允许交叉，一笔支出可同时计入多个标签；标签金额合计不代表资金构成，也不会等于总支出。',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        _NamedAmountList(
          items: snapshot.tags,
          emptyText: '暂无标签数据，可在记账时添加标签',
        ),
        const SectionHeader('重复消费模式'),
        _RecurringList(items: snapshot.recurringPatterns),
        const SectionHeader('异常大额流水'),
        _OutlierList(
          items: snapshot.outliers,
          categoryName: (id) => store.categoryById(id)?.name ?? '未知分类',
        ),
      ],
    );
  }
}

class _RiskSection extends StatelessWidget {
  const _RiskSection({required this.snapshot, required this.store});

  final DeepDiveSnapshot snapshot;
  final LedgerStore store;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader('待报销账龄'),
        _AgingCard(items: snapshot.reimbursementAging),
        const SectionHeader('最早待报销流水'),
        if (snapshot.pendingReimbursements.isEmpty)
          const EmptyState(
            icon: QingheIcons.verified_outlined,
            title: '没有待报销款项',
            message: '所有报销都已经处理完成。',
          )
        else
          GlassPanel(
            padding: EdgeInsets.zero,
            child: Column(
              children: snapshot.pendingReimbursements.take(8).map((entry) {
                final category = store.categoryById(entry.categoryId);
                final age =
                    max(0, DateTime.now().difference(entry.date).inDays);
                return ListTile(
                  leading: Icon(iconFromName(category?.icon ?? 'receipt')),
                  title: Text(
                    entry.description.trim().isEmpty
                        ? category?.name ?? '待报销支出'
                        : entry.description,
                  ),
                  subtitle: Text('$age 天 · ${_date(entry.date)}'),
                  trailing: Text(
                    moneyText(entry.reimbursementRemaining),
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                );
              }).toList(),
            ),
          ),
        const SectionHeader('预算风险预测'),
        _BudgetRiskList(items: snapshot.budgetRisks),
      ],
    );
  }
}

class _QualitySection extends StatelessWidget {
  const _QualitySection({required this.snapshot});

  final DeepDiveSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final issueCount = snapshot.dataQuality.fold<int>(
      0,
      (sum, item) => sum + item.count,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GlassPanel(
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: (issueCount == 0
                        ? AnalyticsPalette.positive
                        : AnalyticsPalette.warning)
                    .withValues(alpha: .14),
                child: Icon(
                  issueCount == 0
                      ? QingheIcons.verified_rounded
                      : QingheIcons.data_exploration_rounded,
                  color: issueCount == 0
                      ? AnalyticsPalette.positive
                      : AnalyticsPalette.warning,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      issueCount == 0 ? '数据记录完整' : '发现 $issueCount 个可改进点',
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                    const Text('这里不自动修改流水，只提示可能影响统计可信度的记录。'),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SectionHeader('数据质量检查'),
        GlassPanel(
          padding: EdgeInsets.zero,
          child: Column(
            children: snapshot.dataQuality.map((item) {
              return ListTile(
                leading: CircleAvatar(
                  radius: 17,
                  child: Text('${item.count}'),
                ),
                title: Text(
                  item.label,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(item.detail),
                trailing: Icon(
                  item.count == 0
                      ? QingheIcons.check_circle_outline
                      : QingheIcons.info_outline,
                ),
              );
            }).toList(),
          ),
        ),
        const SectionHeader('指标解释'),
        const GlassPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Definition(
                title: '净支出',
                detail: '原始支出减去已到账报销金额，用于预算占用和实际负担分析。',
              ),
              _Definition(
                title: '波动系数',
                detail: '单笔支出的标准差除以平均值，越高表示消费金额越不稳定。',
              ),
              _Definition(
                title: '异常大额',
                detail: '使用四分位距识别明显高于常规分布的支出，仅作为复核提示。',
              ),
              _Definition(
                title: '预算预测',
                detail: '按已过去天数的平均消耗速度，外推至预算周期结束。',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

List<HeatmapDay> _heatmapFromEntries(List<LedgerEntry> entries) {
  if (entries.isEmpty) return const <HeatmapDay>[];
  final byDate = <DateTime, List<LedgerEntry>>{};
  for (final entry in entries) {
    final day = DateTime(entry.date.year, entry.date.month, entry.date.day);
    byDate.putIfAbsent(day, () => <LedgerEntry>[]).add(entry);
  }
  final days = byDate.keys.toList()..sort();
  return days.map((day) {
    final values = byDate[day]!;
    var expense = 0;
    var income = 0;
    for (final entry in values) {
      if (entry.type == EntryType.expense) {
        expense += entry.amount;
      } else if (!entry.isRefund) {
        income += entry.amount;
      }
    }
    return HeatmapDay(
      date: day,
      expense: expense,
      income: income,
      count: values.length,
    );
  }).toList(growable: false);
}

class _CompositionStrip extends StatelessWidget {
  const _CompositionStrip({required this.items, required this.emptyText});

  final List<NamedAmount> items;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return GlassPanel(child: Center(child: Text(emptyText)));
    final total = items.fold<int>(0, (sum, item) => sum + item.amount);
    final colors = AnalyticsPalette.categories;
    return GlassPanel(
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: SizedBox(
              height: 18,
              child: Row(
                children: List.generate(items.length, (index) {
                  final item = items[index];
                  return Expanded(
                    flex: max(1, item.amount),
                    child: ColoredBox(color: colors[index % colors.length]),
                  );
                }),
              ),
            ),
          ),
          const SizedBox(height: 14),
          ...List.generate(items.length, (index) {
            final item = items[index];
            final share = total <= 0 ? 0.0 : item.amount / total;
            return Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: colors[index % colors.length],
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(item.label)),
                  Text('${(share * 100).toStringAsFixed(1)}%'),
                  const SizedBox(width: 8),
                  Text(
                    moneyText(item.amount),
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _DistributionColumns extends StatelessWidget {
  const _DistributionColumns({required this.items});

  final List<DistributionBucket> items;

  @override
  Widget build(BuildContext context) {
    final maximum = max(
      1,
      items.fold<int>(0, (value, item) => max(value, item.amount)),
    );
    return GlassPanel(
      child: SizedBox(
        height: 190,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: items.map((item) {
            final ratio = item.amount / maximum;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text('${item.count}',
                        style: Theme.of(context).textTheme.labelSmall),
                    const SizedBox(height: 5),
                    Container(
                      width: 5,
                      height: 18 + 88 * ratio,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                    Transform.translate(
                      offset: const Offset(0, -3),
                      child: Container(
                        width: 13,
                        height: 13,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primary,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Theme.of(context)
                                .colorScheme
                                .surfaceContainerLowest,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(item.label,
                        style: Theme.of(context).textTheme.labelSmall),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _NamedAmountList extends StatelessWidget {
  const _NamedAmountList({required this.items, required this.emptyText});

  final List<NamedAmount> items;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return GlassPanel(child: Center(child: Text(emptyText)));
    }
    final maximum = max(1, items.first.amount);
    return GlassPanel(
      child: Column(
        children: items.take(10).map((item) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.label,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                    Text('${item.count}笔 · ${moneyText(item.amount)}'),
                  ],
                ),
                const SizedBox(height: 7),
                ProgressBar(value: item.amount / maximum),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _DistributionCard extends StatelessWidget {
  const _DistributionCard({required this.items});

  final List<DistributionBucket> items;

  @override
  Widget build(BuildContext context) {
    final maximum = max(
      1,
      items.fold<int>(0, (value, item) => max(value, item.amount)),
    );
    return GlassPanel(
      child: Column(
        children: items.map((item) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 13),
            child: Row(
              children: [
                SizedBox(width: 82, child: Text(item.label)),
                Expanded(child: ProgressBar(value: item.amount / maximum)),
                const SizedBox(width: 10),
                SizedBox(
                  width: 96,
                  child: Text(
                    '${moneyText(item.amount)} · ${item.count}笔',
                    textAlign: TextAlign.end,
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _RecurringList extends StatelessWidget {
  const _RecurringList({required this.items});

  final List<RecurringPattern> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const GlassPanel(child: Center(child: Text('尚未识别到重复消费模式')));
    }
    return GlassPanel(
      padding: EdgeInsets.zero,
      child: Column(
        children: items.map((item) {
          final interval = item.intervalDays < 1
              ? '同日多次'
              : '约每 ${item.intervalDays.toStringAsFixed(0)} 天';
          return ListTile(
            leading: const Icon(QingheIcons.repeat_rounded),
            title: Text(
              item.description,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
                '$interval · ${item.count} 次 · 均值 ${moneyText(item.average)}'),
            trailing: Text(
              moneyText(item.total),
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _OutlierList extends StatelessWidget {
  const _OutlierList({required this.items, required this.categoryName});

  final List<OutlierTransaction> items;
  final String Function(String) categoryName;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const GlassPanel(child: Center(child: Text('没有检测到明显异常的大额流水')));
    }
    return GlassPanel(
      padding: EdgeInsets.zero,
      child: Column(
        children: items.map((item) {
          final entry = item.entry;
          return ListTile(
            leading: const Icon(QingheIcons.priority_high_rounded),
            title: Text(
              entry.description.trim().isEmpty
                  ? categoryName(entry.categoryId)
                  : entry.description,
            ),
            subtitle: Text(
              '${categoryName(entry.categoryId)} · ${_date(entry.date)} · '
              '约为中位数 ${item.multiplier.toStringAsFixed(1)} 倍',
            ),
            trailing: Text(
              moneyText(entry.amount),
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
                fontWeight: FontWeight.w900,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _AgingCard extends StatelessWidget {
  const _AgingCard({required this.items});

  final List<ReimbursementAging> items;

  @override
  Widget build(BuildContext context) {
    final maximum = max(
      1,
      items.fold<int>(0, (value, item) => max(value, item.amount)),
    );
    return GlassPanel(
      child: Column(
        children: items.map((item) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 13),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: Text(item.label)),
                    Text('${item.count}笔 · ${moneyText(item.amount)}'),
                  ],
                ),
                const SizedBox(height: 6),
                ProgressBar(value: item.amount / maximum),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _BudgetRiskList extends StatelessWidget {
  const _BudgetRiskList({required this.items});

  final List<BudgetRiskItem> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const GlassPanel(child: Center(child: Text('暂无进行中的预算')));
    }
    return Column(
      children: items.map((item) {
        final danger = item.forecastRatio >= 1;
        final color = danger
            ? Theme.of(context).colorScheme.error
            : item.forecastRatio >= .85
                ? AnalyticsPalette.warning
                : AnalyticsPalette.positive;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: GlassPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.budget.name,
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: .12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        item.riskLabel,
                        style: TextStyle(
                            color: color, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ProgressBar(value: item.utilization.clamp(0.0, 1.0)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: Text('已用 ${moneyText(item.spent)}')),
                    Text(
                      '预测 ${moneyText(item.forecast)} · ${item.forecastMethod}',
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '时间进度 ${(item.elapsedRatio * 100).toStringAsFixed(0)}% · '
                  '预算使用 ${(item.utilization * 100).toStringAsFixed(0)}%',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _TopTransactions extends StatelessWidget {
  const _TopTransactions({required this.entries, required this.categoryName});

  final List<LedgerEntry> entries;
  final String Function(String) categoryName;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return const GlassPanel(child: Center(child: Text('暂无支出流水')));
    }
    return GlassPanel(
      padding: EdgeInsets.zero,
      child: Column(
        children: entries.take(8).map((entry) {
          return ListTile(
            leading: const Icon(QingheIcons.receipt_long_outlined),
            title: Text(
              entry.description.trim().isEmpty
                  ? categoryName(entry.categoryId)
                  : entry.description,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
                '${categoryName(entry.categoryId)} · ${_date(entry.date)}'),
            trailing: Text(
              moneyText(entry.amount),
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _Definition extends StatelessWidget {
  const _Definition({required this.title, required this.detail});

  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
          const SizedBox(height: 3),
          Text(detail),
        ],
      ),
    );
  }
}

String _sourceLabel(String source) => switch (source) {
      'wechat' => '微信支付',
      'alipay' => '支付宝',
      'manual' => '手动记账',
      _ => source,
    };

String _date(DateTime value) =>
    '${value.year}-${value.month.toString().padLeft(2, '0')}-'
    '${value.day.toString().padLeft(2, '0')}';
