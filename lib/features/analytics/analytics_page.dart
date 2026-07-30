import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/qinghe_icons.dart';

import '../../models/entities.dart';
import '../../state/ledger_scope.dart';
import '../../widgets/qinghe_widgets.dart';
import 'analytics_charts.dart';
import 'analytics_period_picker.dart';
import 'analytics_detail_page.dart';
import 'domain/analytics_engine.dart';
import 'analytics_ui_components.dart';
import 'deep_dive_page.dart';

part 'sections/header_widgets.dart';
part 'sections/overview_section.dart';
part 'sections/trend_section.dart';
part 'sections/structure_section.dart';
part 'sections/tools_section.dart';

enum _AnalyticsSection { overview, trend, structure, tools }

void _openAnalyticsDetail(
  BuildContext context,
  AnalyticsPeriod period,
  AnalyticsDetailKind kind,
) {
  Navigator.push<void>(
    context,
    MaterialPageRoute(
      builder: (_) => AnalyticsDetailPage(kind: kind, period: period),
    ),
  );
}

class AnalyticsPage extends StatefulWidget {
  const AnalyticsPage({super.key});

  @override
  State<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<AnalyticsPage> {
  AnalyticsPeriodKind periodKind = AnalyticsPeriodKind.month;
  DateTime anchor = DateTime.now();
  DateTime? customStart;
  DateTime? customEnd;
  _AnalyticsSection section = _AnalyticsSection.overview;
  bool showExpense = true;
  bool showIncome = true;

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final period = _resolvedPeriod();
    final snapshot = AnalyticsEngine.build(
      period: period,
      entries: store.entries,
      categories: store.categories,
      wallets: store.wallets,
      budgets: store.budgets,
      budgetItems: store.budgetItems,
      reimbursementEvents: store.reimbursementEvents,
    );

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 50,
        titleSpacing: 14,
        title: PopupMenuButton<_AnalyticsSection>(
          tooltip: '切换分析视图',
          initialValue: section,
          onSelected: (value) => setState(() => section = value),
          itemBuilder: (context) => const [
            PopupMenuItem(
              value: _AnalyticsSection.overview,
              child: Text('分析总览'),
            ),
            PopupMenuItem(
              value: _AnalyticsSection.trend,
              child: Text('趋势'),
            ),
            PopupMenuItem(
              value: _AnalyticsSection.structure,
              child: Text('消费结构'),
            ),
            PopupMenuItem(
              value: _AnalyticsSection.tools,
              child: Text('分析工具'),
            ),
          ],
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _sectionTitle(section),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontSize: 19.5,
                      height: 1,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -.18,
                    ),
              ),
              const SizedBox(width: 5),
              const Icon(QingheIcons.chevron_down, size: 16),
            ],
          ),
        ),
        actions: [
          Semantics(
            button: true,
            label: '打开超级工作台',
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => DeepDiveAnalyticsPage(
                    initialStart: period.start,
                    initialEnd: period.end,
                  ),
                ),
              ),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(QingheIcons.data_exploration_rounded, size: 19),
                    SizedBox(height: 1),
                    Text(
                      '工作台',
                      style: TextStyle(
                          fontSize: 10.4,
                          height: 1,
                          fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: '选择分析日期',
            onPressed: _pickAnchor,
            visualDensity: VisualDensity.compact,
            icon: const Icon(QingheIcons.today_rounded),
          ),
        ],
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onHorizontalDragEnd: (details) {
          final velocity = details.primaryVelocity ?? 0;
          if (velocity.abs() < 280) return;
          _moveSection(velocity < 0 ? 1 : -1);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 104),
          children: [
            _PeriodSelector(
              kind: periodKind,
              period: period,
              isCustomRange: customStart != null && customEnd != null,
              onKindChanged: (value) {
                setState(() {
                  periodKind = value;
                  customStart = null;
                  customEnd = null;
                });
              },
              onPrevious: () => setState(() {
                final shifted = period.shift(-1);
                if (shifted.customRange) {
                  customStart = shifted.start;
                  customEnd = DateTime(
                    shifted.end.year,
                    shifted.end.month,
                    shifted.end.day,
                  );
                } else {
                  anchor = shifted.anchor;
                }
              }),
              onNext: () => setState(() {
                final shifted = period.shift(1);
                if (shifted.customRange) {
                  customStart = shifted.start;
                  customEnd = DateTime(
                    shifted.end.year,
                    shifted.end.month,
                    shifted.end.day,
                  );
                } else {
                  anchor = shifted.anchor;
                }
              }),
              onPickCustomRange: _pickCustomRange,
              onClearCustomRange: () => setState(() {
                customStart = null;
                customEnd = null;
              }),
            ),
            const SizedBox(height: 10),
            if (section == _AnalyticsSection.overview) ...[
              _FinancialPulseHero(
                snapshot: snapshot,
                showHealthScore: store.showHealthScore,
              ),
              const SizedBox(height: 10),
              _KpiSummaryStrip(snapshot: snapshot),
              const SizedBox(height: 12),
            ],
            AnimatedSwitcher(
              duration: LedgerScope.of(context).reducedMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 260),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) {
                final curved = CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOutCubic,
                );
                return FadeTransition(
                  opacity: curved,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(.025, 0),
                      end: Offset.zero,
                    ).animate(curved),
                    child: child,
                  ),
                );
              },
              child: KeyedSubtree(
                key: ValueKey('${period.label}-${section.name}'),
                child: _buildSection(context, snapshot),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _sectionTitle(_AnalyticsSection value) => switch (value) {
        _AnalyticsSection.overview => '分析',
        _AnalyticsSection.trend => '趋势',
        _AnalyticsSection.structure => '消费结构',
        _AnalyticsSection.tools => '分析工具',
      };

  void _moveSection(int delta) {
    final values = _AnalyticsSection.values;
    final next = (section.index + delta).clamp(0, values.length - 1).toInt();
    if (next != section.index) {
      setState(() => section = values[next]);
    }
  }

  AnalyticsPeriod _resolvedPeriod() {
    if (customStart != null && customEnd != null) {
      return AnalyticsPeriod.customRange(customStart!, customEnd!);
    }
    return AnalyticsPeriod.fromAnchor(periodKind, anchor);
  }

  Future<void> _pickAnchor() async {
    if (customStart != null && customEnd != null) {
      await _pickCustomRange();
      return;
    }
    final value = await showQingheAnalyticsPeriodPicker(
      context: context,
      initialAnchor: anchor,
      kind: periodKind,
    );
    if (value != null && mounted) {
      setState(() {
        anchor = value;
        customStart = null;
        customEnd = null;
      });
    }
  }

  Future<void> _pickCustomRange() async {
    final current = _resolvedPeriod();
    final value = await showQingheDateRangePicker(
      context: context,
      initialStart: customStart ?? current.start,
      initialEnd: customEnd ??
          DateTime(
            current.end.year,
            current.end.month,
            current.end.day,
          ),
      title: '自选分析时间段',
    );
    if (value != null && mounted) {
      setState(() {
        customStart = value.start;
        customEnd = value.end;
      });
    }
  }

  Widget _buildSection(BuildContext context, AnalyticsSnapshot snapshot) {
    switch (section) {
      case _AnalyticsSection.overview:
        return _OverviewSection(snapshot: snapshot);
      case _AnalyticsSection.trend:
        return _TrendSection(
          snapshot: snapshot,
          showExpense: showExpense,
          showIncome: showIncome,
          onExpenseChanged: (value) {
            setState(() {
              showExpense = value || !showIncome;
            });
          },
          onIncomeChanged: (value) {
            setState(() {
              showIncome = value || !showExpense;
            });
          },
        );
      case _AnalyticsSection.structure:
        return _StructureSection(snapshot: snapshot);
      case _AnalyticsSection.tools:
        return _ToolsSection(snapshot: snapshot);
    }
  }
}
