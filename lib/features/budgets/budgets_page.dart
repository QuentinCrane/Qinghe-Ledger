import 'dart:math' as math;
import 'dart:ui';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/accounting_period.dart';
import '../../core/qinghe_icons.dart';
import '../../core/qinghe_motion.dart';
import '../../models/entities.dart';
import '../../state/ledger_scope.dart';
import '../../state/ledger_store.dart';
import '../../widgets/qinghe_widgets.dart';
import 'budget_calendar_sheet.dart';
import 'budget_detail_page.dart';
import 'budget_editor_page.dart';
import 'budget_settlement_page.dart';
import 'budget_templates_page.dart';

enum _BudgetPeriodMode { month, quarter, year }

class _BudgetPeriodRange {
  const _BudgetPeriodRange({
    required this.start,
    required this.end,
    required this.label,
    required this.subtitle,
  });

  final DateTime start;
  final DateTime end;
  final String label;
  final String subtitle;

  bool overlaps(Budget budget) =>
      !budget.end.isBefore(start) && !budget.start.isAfter(end);

  static _BudgetPeriodRange resolve(
    DateTime anchor,
    _BudgetPeriodMode mode, {
    bool useCustomAccountingCalendar = false,
    int accountingCycleStartDay = 1,
    int fiscalYearStartMonth = 1,
  }) {
    final bounds = AccountingPeriodBounds.resolve(
      date: anchor,
      unit: switch (mode) {
        _BudgetPeriodMode.month => AccountingPeriodUnit.month,
        _BudgetPeriodMode.quarter => AccountingPeriodUnit.quarter,
        _BudgetPeriodMode.year => AccountingPeriodUnit.year,
      },
      useCustomCalendar: useCustomAccountingCalendar,
      cycleStartDay: accountingCycleStartDay,
      fiscalYearStartMonth: fiscalYearStartMonth,
    );
    return _BudgetPeriodRange(
      start: bounds.start,
      end: bounds.end,
      label: bounds.label,
      subtitle:
          '${DateFormat('yyyy.MM.dd').format(bounds.start)} — ${DateFormat('yyyy.MM.dd').format(bounds.end)}',
    );
  }
}
class _BudgetDashboardData {
  const _BudgetDashboardData({
    required this.budgets,
    required this.items,
    required this.total,
    required this.spent,
  });

  final List<Budget> budgets;
  final List<_BudgetItemSnapshot> items;
  final int total;
  final int spent;

  int get remaining => math.max(0, total - spent);
  double get progress => total <= 0 ? 0 : spent / total;
}

class _BudgetItemSnapshot {
  const _BudgetItemSnapshot({
    required this.budget,
    required this.item,
    required this.spent,
  });

  final Budget budget;
  final BudgetItem item;
  final int spent;

  double get progress => item.amount <= 0 ? 0 : spent / item.amount;
  int get remaining => math.max(0, item.amount - spent);
}

class BudgetsPage extends StatefulWidget {
  const BudgetsPage({super.key});

  @override
  State<BudgetsPage> createState() => _BudgetsPageState();
}

class _BudgetsPageState extends State<BudgetsPage> {
  _BudgetPeriodMode _mode = _BudgetPeriodMode.month;
  DateTime _anchor = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final range = _BudgetPeriodRange.resolve(
      _anchor,
      _mode,
      useCustomAccountingCalendar: store.useCustomAccountingCalendar,
      accountingCycleStartDay: store.accountingCycleStartDay,
      fiscalYearStartMonth: store.fiscalYearStartMonth,
    );
    final data = _dashboardData(store, range);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        titleSpacing: 18,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              '预算',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
            const SizedBox(width: 7),
            InfoIconButton(
              title: '预算如何计算',
              message: '预算使用“原支出－已报销－已退款”作为实际消耗。顶部月度、季度、年度和日历共同管理当前页面的统计范围。',
              iconSize: 14,
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: '选择日期',
            onPressed: _pickAnchor,
            icon: const Icon(QingheIcons.calendar_today_outlined),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                visualDensity: VisualDensity.compact,
              ),
              onPressed: () => _openEditor(context),
              icon: const Icon(QingheIcons.add, size: 17),
              label: const Text('新增预算'),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 128),
        children: [
          _BudgetPeriodSelector(
            mode: _mode,
            range: range,
            onModeChanged: (value) => setState(() => _mode = value),
            onPrevious: () => _movePeriod(-1),
            onNext: () => _movePeriod(1),
          ),
          const SizedBox(height: 14),
          QingheSectionSwitcher(
            appReducedMotion: store.reducedMotion,
            child: KeyedSubtree(
              key: ValueKey(
                '${range.label}-${data.budgets.length}-${data.items.length}',
              ),
              child: data.budgets.isEmpty
                  ? _EmptyBudgetOverview(
                      onCreate: () => _openEditor(context),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _BudgetOverviewCard(data: data),
                        const SizedBox(height: 12),
                        _CreateBudgetPrompt(
                          onTap: () => _openEditor(context),
                        ),
                        const SizedBox(height: 16),
                        SectionHeader(
                          '分类预算进度',
                          action: '查看全部',
                          onAction: () =>
                              _showAllBudgets(context, data.budgets),
                        ),
                        if (data.items.isEmpty)
                          GlassPanel(
                            padding: const EdgeInsets.all(18),
                            child: Row(
                              children: [
                                Icon(
                                  QingheIcons.category_outlined,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                                const SizedBox(width: 12),
                                const Expanded(
                                  child: Text(
                                    '当前预算暂未设置分类小项，可编辑预算后添加。',
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          GlassPanel(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            child: Column(
                              children: [
                                for (var index = 0;
                                    index < math.min(data.items.length, 6);
                                    index++) ...[
                                  _BudgetProgressRow(
                                    snapshot: data.items[index],
                                    onTap: () =>
                                        _openDetail(context, data.items[index]),
                                  ),
                                  if (index <
                                      math.min(data.items.length, 6) - 1)
                                    const Divider(height: 1),
                                ],
                              ],
                            ),
                          ),
                      ],
                    ),
            ),
          ),
          if (store.budgets.any(
            (budget) => budget.status == BudgetStatus.archived,
          )) ...[
            const SizedBox(height: 18),
            SectionHeader(
              '历史预算',
              action: '结算档案',
              onAction: () => Navigator.push(
                context,
                QinghePageRoute(
                  builder: (_) => const BudgetSettlementsPage(),
                ),
              ),
            ),
            _ArchivedBudgetStrip(
              budgets: store.budgets
                  .where((budget) => budget.status == BudgetStatus.archived)
                  .toList()
                ..sort((a, b) => b.end.compareTo(a.end)),
            ),
          ],
        ],
      ),
    );
  }

  _BudgetDashboardData _dashboardData(
    LedgerStore store,
    _BudgetPeriodRange range,
  ) {
    final budgets = store.budgets
        .where(
          (budget) =>
              budget.status == BudgetStatus.active && range.overlaps(budget),
        )
        .toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    final budgetIds = budgets.map((item) => item.id).toSet();
    final items = store.budgetItems
        .where((item) => budgetIds.contains(item.budgetId))
        .map(
          (item) => _BudgetItemSnapshot(
            budget: budgets.firstWhere((budget) => budget.id == item.budgetId),
            item: item,
            spent: store.spentForItem(item.id),
          ),
        )
        .toList()
      ..sort((a, b) => b.progress.compareTo(a.progress));
    final total = budgets.fold<int>(0, (sum, budget) => sum + budget.totalAmount);
    final spent = budgets.fold<int>(
      0,
      (sum, budget) => sum + store.spentForBudget(budget.id),
    );
    return _BudgetDashboardData(
      budgets: budgets,
      items: items,
      total: total,
      spent: spent,
    );
  }

  Future<void> _pickAnchor() async {
    final selected = await showQingheCalendarPicker(
      context: context,
      initialDate: _anchor,
      title: '选择预算统计日期',
    );
    if (selected != null && mounted) {
      setState(() => _anchor = selected);
    }
  }

  void _movePeriod(int direction) {
    final store = LedgerScope.read(context);
    final range = _BudgetPeriodRange.resolve(
      _anchor,
      _mode,
      useCustomAccountingCalendar: store.useCustomAccountingCalendar,
      accountingCycleStartDay: store.accountingCycleStartDay,
      fiscalYearStartMonth: store.fiscalYearStartMonth,
    );
    final monthDelta = switch (_mode) {
      _BudgetPeriodMode.month => direction,
      _BudgetPeriodMode.quarter => direction * 3,
      _BudgetPeriodMode.year => direction * 12,
    };
    setState(() {
      _anchor = DateTime(
        range.start.year,
        range.start.month + monthDelta,
        store.useCustomAccountingCalendar
            ? store.accountingCycleStartDay
            : 1,
      );
    });
  }

  Future<void> _openEditor(BuildContext context, {Budget? existing}) async {
    await Navigator.push<void>(
      context,
      QinghePageRoute(
        builder: (_) => BudgetEditorPage(
          existingBudget: existing,
          initialDate: _BudgetPeriodRange.resolve(
            _anchor,
            _mode,
            useCustomAccountingCalendar:
                LedgerScope.read(context).useCustomAccountingCalendar,
            accountingCycleStartDay:
                LedgerScope.read(context).accountingCycleStartDay,
            fiscalYearStartMonth:
                LedgerScope.read(context).fiscalYearStartMonth,
          ).start,
        ),
      ),
    );
  }

  void _openDetail(BuildContext context, _BudgetItemSnapshot snapshot) {
    Navigator.push<void>(
      context,
      QinghePageRoute(
        builder: (_) => BudgetCategoryDetailPage(
          budgetId: snapshot.budget.id,
          itemId: snapshot.item.id,
        ),
      ),
    );
  }

  void _showAllBudgets(BuildContext context, List<Budget> budgets) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: .72,
          minChildSize: .45,
          maxChildSize: .94,
          builder: (context, controller) => ListView(
            controller: controller,
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
            children: [
              Text(
                '当前范围内的预算',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
              ),
              const SizedBox(height: 14),
              for (final budget in budgets)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: GlassPanel(
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _openEditor(this.context, existing: budget);
                    },
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                budget.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${DateFormat('yyyy.MM.dd').format(budget.start)} — ${DateFormat('yyyy.MM.dd').format(budget.end)}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        MoneyText(budget.totalAmount, size: 17),
                        const SizedBox(width: 6),
                        const Icon(QingheIcons.next, size: 18),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _BudgetPeriodSelector extends StatelessWidget {
  const _BudgetPeriodSelector({
    required this.mode,
    required this.range,
    required this.onModeChanged,
    required this.onPrevious,
    required this.onNext,
  });

  final _BudgetPeriodMode mode;
  final _BudgetPeriodRange range;
  final ValueChanged<_BudgetPeriodMode> onModeChanged;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GlassPanel(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 9),
      radius: 22,
      child: Column(
        children: [
          SegmentedButton<_BudgetPeriodMode>(
            showSelectedIcon: false,
            style: ButtonStyle(
              visualDensity: VisualDensity.compact,
              side: const WidgetStatePropertyAll(BorderSide.none),
              shape: WidgetStatePropertyAll(
                RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              backgroundColor: WidgetStateProperty.resolveWith((states) {
                return states.contains(WidgetState.selected)
                    ? scheme.surface
                    : scheme.surfaceContainer;
              }),
              foregroundColor: WidgetStateProperty.resolveWith((states) {
                return states.contains(WidgetState.selected)
                    ? scheme.primary
                    : scheme.onSurfaceVariant;
              }),
            ),
            segments: const [
              ButtonSegment(
                value: _BudgetPeriodMode.month,
                label: Text('月度'),
              ),
              ButtonSegment(
                value: _BudgetPeriodMode.quarter,
                label: Text('季度'),
              ),
              ButtonSegment(
                value: _BudgetPeriodMode.year,
                label: Text('年度'),
              ),
            ],
            selected: {mode},
            onSelectionChanged: (values) => onModeChanged(values.first),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              IconButton(
                tooltip: '上一周期',
                onPressed: onPrevious,
                icon: const Icon(QingheIcons.chevron_left),
              ),
              Expanded(
                child: Column(
                  children: [
                    AnimatedSwitcher(
                      duration: QingheMotion.resolve(
                        context,
                        QingheMotion.small,
                      ),
                      switchInCurve: QingheMotion.enter,
                      switchOutCurve: QingheMotion.exit,
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, .2),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      ),
                      child: Text(
                        range.label,
                        key: ValueKey(range.label),
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      range.subtitle,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: '下一周期',
                onPressed: onNext,
                icon: const Icon(QingheIcons.chevron_right),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BudgetOverviewCard extends StatelessWidget {
  const _BudgetOverviewCard({required this.data});

  final _BudgetDashboardData data;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final progress = data.progress;
    final over = progress > 1;
    final progressColor = over || progress >= .9
        ? const Color(0xFFFF633D)
        : progress >= .75
            ? const Color(0xFFEAA53A)
            : scheme.primary;

    return GlassPanel(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      radius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '预算总览',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              SizedBox(
                width: 150,
                height: 150,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    PieChart(
                      PieChartData(
                        startDegreeOffset: -90,
                        sectionsSpace: 2,
                        centerSpaceRadius: 48,
                        sections: [
                          PieChartSectionData(
                            value: math.max(.01, progress.clamp(0, 1).toDouble()),
                            color: progressColor,
                            radius: 14,
                            showTitle: false,
                          ),
                          PieChartSectionData(
                            value: math.max(.01, 1 - progress.clamp(0, 1).toDouble()),
                            color: scheme.surfaceContainerHighest,
                            radius: 10,
                            showTitle: false,
                          ),
                        ],
                      ),
                      duration: QingheMotion.resolve(context, QingheMotion.data),
                      curve: QingheMotion.enter,
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${(progress * 100).round()}%',
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w900,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                        Text(
                          over ? '已超预算' : '已使用',
                          style: Theme.of(context)
                              .textTheme
                              .labelMedium
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  children: [
                    _OverviewMetric(
                      label: '已使用',
                      value: data.spent,
                      color: over ? scheme.error : scheme.onSurface,
                    ),
                    const SizedBox(height: 12),
                    _OverviewMetric(label: '预算总额', value: data.total),
                    const SizedBox(height: 12),
                    _OverviewMetric(
                      label: over ? '超出金额' : '剩余可用',
                      value: over ? data.spent - data.total : data.remaining,
                      color: over ? scheme.error : scheme.primary,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                over
                    ? QingheIcons.error_outline_rounded
                    : QingheIcons.eco_rounded,
                size: 17,
                color: over ? scheme.error : scheme.primary,
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  over
                      ? '本周期预算已超出，请检查增长最快的分类。'
                      : progress >= .85
                          ? '预算接近上限，建议控制未来几天的非必要支出。'
                          : '整体可控，继续保持当前消费节奏。',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OverviewMetric extends StatelessWidget {
  const _OverviewMetric({required this.label, required this.value, this.color});

  final String label;
  final int value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ),
        MoneyText(
          value,
          size: 18,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _CreateBudgetPrompt extends StatelessWidget {
  const _CreateBudgetPrompt({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          decoration: BoxDecoration(
            color: scheme.primary.withValues(alpha: .055),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: scheme.primary.withValues(alpha: .65),
              style: BorderStyle.solid,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: scheme.primary,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(QingheIcons.add, color: scheme.onPrimary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '创建新预算',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                            color: scheme.primary,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '按分类或按总额快速开始',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const Icon(QingheIcons.next),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyBudgetOverview extends StatelessWidget {
  const _EmptyBudgetOverview({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 22),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Theme.of(context).colorScheme.primaryContainer,
            ),
            child: Icon(
              QingheIcons.wallet,
              size: 34,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '当前周期还没有预算',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            '创建预算后，可以追踪使用进度、每日趋势和超支风险。',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(QingheIcons.add),
              label: const Text('创建第一个预算'),
            ),
          ),
        ],
      ),
    );
  }
}

class _BudgetProgressRow extends StatelessWidget {
  const _BudgetProgressRow({required this.snapshot, required this.onTap});

  final _BudgetItemSnapshot snapshot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = Color(snapshot.item.color);
    final progress = snapshot.progress;
    final danger = progress >= .9;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: .13),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      iconFromName(snapshot.item.icon),
                      color: color,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          snapshot.item.name,
                          style: const TextStyle(fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '预算 ${moneyText(snapshot.item.amount)}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        moneyText(snapshot.spent),
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      Text(
                        '${(progress * 100).round()}%',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: danger ? scheme.error : scheme.primary,
                              fontWeight: FontWeight.w900,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 3),
                  const Icon(QingheIcons.next, size: 17),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress.clamp(0, 1).toDouble(),
                  minHeight: 5,
                  backgroundColor: scheme.surfaceContainerHighest,
                  valueColor: AlwaysStoppedAnimation(
                    danger ? const Color(0xFFFF633D) : color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArchivedBudgetStrip extends StatelessWidget {
  const _ArchivedBudgetStrip({required this.budgets});

  final List<Budget> budgets;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 104,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: math.min(budgets.length, 8),
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final budget = budgets[index];
          return SizedBox(
            width: 210,
            child: GlassPanel(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      const Icon(QingheIcons.archive, size: 18),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          budget.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w900),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  MoneyText(budget.totalAmount, size: 18),
                  const SizedBox(height: 2),
                  Text(
                    DateFormat('yyyy.MM.dd').format(budget.end),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
