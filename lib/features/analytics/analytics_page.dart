import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/qinghe_icons.dart';
import '../../core/qinghe_motion.dart';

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
    QinghePageRoute(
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
  final ScrollController analyticsScrollController = ScrollController();
  final ValueNotifier<double> controlsCollapseProgress =
      ValueNotifier<double>(0);

  @override
  void initState() {
    super.initState();
    analyticsScrollController.addListener(_handleAnalyticsScroll);
  }

  @override
  void dispose() {
    analyticsScrollController
      ..removeListener(_handleAnalyticsScroll)
      ..dispose();
    controlsCollapseProgress.dispose();
    super.dispose();
  }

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
        title: ValueListenableBuilder<double>(
          valueListenable: controlsCollapseProgress,
          builder: (context, progress, _) => Stack(
            alignment: Alignment.centerLeft,
            children: [
              Opacity(
                opacity: 1 - progress,
                child: Transform.translate(
                  offset: Offset(0, -3 * progress),
                  child: const Text(
                    '分析',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 20,
                      height: 1,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              Opacity(
                opacity: progress,
                child: Transform.translate(
                  offset: Offset(0, 4 * (1 - progress)),
                  child: Text(
                    '分析 · ${period.label}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 18,
                      height: 1,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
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
                QinghePageRoute(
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
        child: CustomScrollView(
          controller: analyticsScrollController,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverPersistentHeader(
              pinned: true,
              delegate: _AnalyticsControlsHeaderDelegate(
                reducedMotion: MediaQuery.disableAnimationsOf(context),
                expandedHeader: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                  child: Column(
                    children: [
                      _PeriodSelector(
                        kind: periodKind,
                        period: period,
                        isCustomRange:
                            customStart != null && customEnd != null,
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
                      const SizedBox(height: 8),
                      _AnalyticsSectionTabs(
                        value: section,
                        onChanged: (value) => setState(() => section = value),
                      ),
                    ],
                  ),
                ),
                collapsedHeader: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                  child: _AnalyticsSectionTabs(
                    value: section,
                    onChanged: (value) => setState(() => section = value),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 104),
              sliver: SliverList(
                delegate: SliverChildListDelegate(
                  [
                    QingheSectionSwitcher(
                      appReducedMotion: store.reducedMotion,
                      child: KeyedSubtree(
                        key: ValueKey(section.name),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (section == _AnalyticsSection.overview) ...[
                              _FinancialPulseHero(
                                snapshot: snapshot,
                                showHealthScore: store.showHealthScore,
                              ),
                              const SizedBox(height: 10),
                              _KpiSummaryStrip(snapshot: snapshot),
                              const SizedBox(height: 12),
                            ],
                            _buildSection(context, snapshot),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleAnalyticsScroll() {
    if (!analyticsScrollController.hasClients) return;
    final progress =
        (analyticsScrollController.offset / 118).clamp(0.0, 1.0).toDouble();
    if ((progress - controlsCollapseProgress.value).abs() > .004) {
      controlsCollapseProgress.value = progress;
    }
  }

  static String _sectionTitle(_AnalyticsSection value) => switch (value) {
        _AnalyticsSection.overview => '分析',
        _AnalyticsSection.trend => '趋势',
        _AnalyticsSection.structure => '消费结构',
        _AnalyticsSection.tools => '工作台',
      };

  Future<void> _showSectionPicker() async {
    final selected = await showModalBottomSheet<_AnalyticsSection>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) {
        final scheme = Theme.of(sheetContext).colorScheme;
        const items = <(_AnalyticsSection, String, IconData)>[
          (_AnalyticsSection.overview, '分析总览', QingheIcons.analytics),
          (_AnalyticsSection.trend, '趋势', QingheIcons.trend),
          (_AnalyticsSection.structure, '消费结构', QingheIcons.category),
          (_AnalyticsSection.tools, '分析工具', QingheIcons.data_exploration_rounded),
        ];
        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                  child: Text(
                    '切换分析视图',
                    style: Theme.of(sheetContext).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
              ),
              for (final item in items)
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  leading: Icon(
                    item.$3,
                    color: item.$1 == section ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                  title: Text(
                    item.$2,
                    style: TextStyle(
                      fontWeight: item.$1 == section ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  trailing: item.$1 == section
                      ? Icon(QingheIcons.check, color: scheme.primary)
                      : null,
                  onTap: () => Navigator.pop(sheetContext, item.$1),
                ),
            ],
          ),
        );
      },
    );
    if (selected != null && mounted) {
      setState(() => section = selected);
    }
  }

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
    final store = LedgerScope.read(context);
    return AnalyticsPeriod.fromAnchor(
      periodKind,
      anchor,
      useCustomAccountingCalendar: store.useCustomAccountingCalendar,
      accountingCycleStartDay: store.accountingCycleStartDay,
      fiscalYearStartMonth: store.fiscalYearStartMonth,
    );
  }

  Future<void> _pickAnchor() async {
    if (customStart != null && customEnd != null) {
      await _pickCustomRange();
      return;
    }
    final store = LedgerScope.read(context);
    final value = await showQingheAnalyticsPeriodPicker(
      context: context,
      initialAnchor: anchor,
      kind: periodKind,
      useCustomAccountingCalendar: store.useCustomAccountingCalendar,
      accountingCycleStartDay: store.accountingCycleStartDay,
      fiscalYearStartMonth: store.fiscalYearStartMonth,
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
