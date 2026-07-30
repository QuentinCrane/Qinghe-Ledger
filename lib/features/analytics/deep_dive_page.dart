import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/qinghe_icons.dart';
import '../../core/qinghe_motion.dart';

import '../../models/entities.dart';
import '../../state/ledger_scope.dart';
import '../../state/ledger_store.dart';
import '../../widgets/qinghe_widgets.dart';
import 'analytics_charts.dart';
import 'domain/analytics_engine.dart';
import 'analytics_period_picker.dart';
import 'domain/deep_dive_engine.dart';

part 'deep_dive/filter_panel.dart';
part 'deep_dive/summary_header.dart';
part 'deep_dive/overview_section.dart';
part 'deep_dive/diagnostic_sections.dart';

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
  bool filtersExpanded = false;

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
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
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
        padding: const EdgeInsets.fromLTRB(10, 1, 10, 96),
        children: [
          _FilterPanel(
            expanded: filtersExpanded,
            onToggle: () => setState(() => filtersExpanded = !filtersExpanded),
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
            onClearWallets: () => setState(walletIds.clear),
            onClearCategories: () => setState(categoryIds.clear),
            onClearTags: () => setState(tags.clear),
            onClearSources: () => setState(sourceIds.clear),
            onNetChanged: (value) => setState(() => useNetExpense = value),
            onReset: () {
              final now = DateTime.now();
              setState(() {
                start = widget.initialStart ?? DateTime(now.year, now.month, 1);
                end = widget.initialEnd ??
                    DateTime(now.year, now.month + 1)
                        .subtract(const Duration(microseconds: 1));
                walletIds.clear();
                categoryIds.clear();
                tags.clear();
                sourceIds.clear();
                useNetExpense = true;
              });
            },
          ),
          const SizedBox(height: 8),
          _DeepDiveHero(snapshot: snapshot),
          const SizedBox(height: 12),
          _AdvancedWorkbenchOverview(
            snapshot: snapshot,
            value: section,
            onChanged: (value) => setState(() => section = value),
          ),
          const SizedBox(height: 10),
          QingheSectionSwitcher(
            appReducedMotion: store.reducedMotion,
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
