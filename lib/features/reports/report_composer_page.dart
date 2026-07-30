import 'package:flutter/material.dart';
import '../../core/accounting_period.dart';
import '../../core/qinghe_icons.dart';

import '../../models/entities.dart';
import '../../state/ledger_scope.dart';
import '../../widgets/qinghe_widgets.dart';
import '../analytics/analytics_charts.dart';
import '../analytics/domain/deep_dive_engine.dart';

enum ReportPreset { month, quarter, year, custom }

class ReportComposerPage extends StatefulWidget {
  const ReportComposerPage({super.key});

  @override
  State<ReportComposerPage> createState() => _ReportComposerPageState();
}

class _ReportComposerPageState extends State<ReportComposerPage> {
  ReportPreset preset = ReportPreset.month;
  late DateTime start;
  late DateTime end;
  late final TextEditingController titleController;
  final TextEditingController noteController = TextEditingController();
  final Set<String> sections = {
    'overview',
    'trend',
    'category',
    'comparison',
    'health',
    'risk',
  };
  bool generating = false;
  bool _periodSettingsApplied = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    start = DateTime(now.year, now.month);
    end = DateTime(now.year, now.month + 1)
        .subtract(const Duration(microseconds: 1));
    titleController = TextEditingController(text: '财务报告');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_periodSettingsApplied) return;
    _periodSettingsApplied = true;
    _applyPreset(preset, notify: false);
    titleController.text = _defaultTitle();
  }

  @override
  void dispose() {
    titleController.dispose();
    noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final preview = DeepDiveEngine.build(
      filter: DeepDiveFilter(start: start, end: end),
      entries: store.entries,
      categories: store.categories,
      wallets: store.wallets,
      budgets: store.budgets,
      budgetItems: store.budgetItems,
      reimbursementEvents: store.reimbursementEvents,
    );

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: const Text(
          '生成财务报告',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 120),
        children: [
          const SectionHeader('报告范围'),
          GlassPanel(
            child: Column(
              children: [
                SegmentedButton<ReportPreset>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: ReportPreset.month, label: Text('月度')),
                    ButtonSegment(
                        value: ReportPreset.quarter, label: Text('季度')),
                    ButtonSegment(value: ReportPreset.year, label: Text('年度')),
                    ButtonSegment(
                        value: ReportPreset.custom, label: Text('自定义')),
                  ],
                  selected: {preset},
                  onSelectionChanged: (values) => _applyPreset(values.first),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _DateTile(
                        label: '开始',
                        value: start,
                        onTap: () => _pickStart(context),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _DateTile(
                        label: '结束',
                        value: end,
                        onTap: () => _pickEnd(context),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SectionHeader('标题与备注'),
          GlassPanel(
            child: Column(
              children: [
                TextField(
                  controller: titleController,
                  decoration: const InputDecoration(
                    labelText: '报告标题',
                    prefixIcon: Icon(QingheIcons.title_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteController,
                  minLines: 3,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: '复盘备注（可选）',
                    hintText: '记录本期背景、异常支出原因、下期计划等。',
                    alignLabelWithHint: true,
                    prefixIcon: Icon(QingheIcons.edit_note_rounded),
                  ),
                ),
              ],
            ),
          ),
          const SectionHeader('报告章节'),
          GlassPanel(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: const {
                'overview': '核心总览',
                'trend': '趋势变化',
                'category': '分类结构',
                'comparison': '周期对比',
                'health': '健康评分',
                'risk': '风险与建议',
              }.entries.map((entry) {
                return _SectionChoice(
                  label: entry.value,
                  selected: sections.contains(entry.key),
                  onChanged: (value) {
                    setState(() {
                      if (value) {
                        sections.add(entry.key);
                      } else {
                        sections.remove(entry.key);
                      }
                    });
                  },
                );
              }).toList(),
            ),
          ),
          const SectionHeader('生成前预览'),
          _PreviewHero(snapshot: preview),
          const SizedBox(height: 12),
          GlassPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '区间趋势',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
                const SizedBox(height: 10),
                InteractiveTrendChart(series: preview.series, height: 220),
              ],
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: generating ? null : () => _generate(context),
            icon: generating
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(QingheIcons.auto_awesome_rounded),
            label: Text(generating ? '正在生成' : '生成并冻结报告'),
          ),
        ],
      ),
    );
  }

  void _applyPreset(ReportPreset value, {bool notify = true}) {
    final now = DateTime.now();
    final store = LedgerScope.read(context);
    late DateTime nextStart;
    late DateTime nextEnd;
    if (value == ReportPreset.custom) {
      nextStart = start;
      nextEnd = end;
    } else {
      final bounds = AccountingPeriodBounds.resolve(
        date: now,
        unit: switch (value) {
          ReportPreset.month => AccountingPeriodUnit.month,
          ReportPreset.quarter => AccountingPeriodUnit.quarter,
          ReportPreset.year => AccountingPeriodUnit.year,
          ReportPreset.custom => AccountingPeriodUnit.month,
        },
        useCustomCalendar: store.useCustomAccountingCalendar,
        cycleStartDay: store.accountingCycleStartDay,
        fiscalYearStartMonth: store.fiscalYearStartMonth,
      );
      nextStart = bounds.start;
      nextEnd = bounds.end;
    }

    void apply() {
      preset = value;
      start = nextStart;
      end = nextEnd;
      if (notify && titleController.text.trim().isNotEmpty) {
        titleController.text = _defaultTitle();
      }
    }

    if (notify) {
      setState(apply);
    } else {
      apply();
    }
  }

  String _defaultTitle() {
    if (preset == ReportPreset.custom) return '自定义财务报告';
    final store = LedgerScope.read(context);
    final bounds = AccountingPeriodBounds.resolve(
      date: start,
      unit: switch (preset) {
        ReportPreset.month => AccountingPeriodUnit.month,
        ReportPreset.quarter => AccountingPeriodUnit.quarter,
        ReportPreset.year => AccountingPeriodUnit.year,
        ReportPreset.custom => AccountingPeriodUnit.month,
      },
      useCustomCalendar: store.useCustomAccountingCalendar,
      cycleStartDay: store.accountingCycleStartDay,
      fiscalYearStartMonth: store.fiscalYearStartMonth,
    );
    return '${bounds.label}财务报告';
  }

  Future<void> _pickStart(BuildContext context) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: start,
      firstDate: DateTime(2000),
      lastDate: end,
    );
    if (selected == null) return;
    setState(() {
      preset = ReportPreset.custom;
      start = selected;
      titleController.text = _defaultTitle();
    });
  }

  Future<void> _pickEnd(BuildContext context) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: end,
      firstDate: start,
      lastDate: DateTime(2100),
    );
    if (selected == null) return;
    setState(() {
      preset = ReportPreset.custom;
      end = DateTime(
        selected.year,
        selected.month,
        selected.day,
        23,
        59,
        59,
        999,
      );
      titleController.text = _defaultTitle();
    });
  }

  Future<void> _generate(BuildContext context) async {
    if (end.isBefore(start)) return;
    if (sections.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请至少选择一个报告章节')),
      );
      return;
    }
    setState(() => generating = true);
    try {
      final report = await LedgerScope.read(context).createReport(
        start,
        end,
        titleController.text,
        note: noteController.text.trim(),
        includedSections: sections.toList(growable: false),
      );
      if (context.mounted) Navigator.pop(context, report);
    } finally {
      if (mounted) setState(() => generating = false);
    }
  }
}

class _SectionChoice extends StatelessWidget {
  const _SectionChoice({
    required this.label,
    required this.selected,
    required this.onChanged,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: onChanged,
    );
  }
}

class _DateTile extends StatelessWidget {
  const _DateTile(
      {required this.label, required this.value, required this.onTap});

  final String label;
  final DateTime value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Ink(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.labelSmall),
            const SizedBox(height: 4),
            Text(
              _date(value),
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          ],
        ),
      ),
    );
  }
}

class _PreviewHero extends StatelessWidget {
  const _PreviewHero({required this.snapshot});

  final DeepDiveSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      radius: 28,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(child: Icon(QingheIcons.preview_rounded)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '${snapshot.transactionCount} 笔流水将被写入不可变快照',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 20,
            runSpacing: 12,
            children: [
              _Metric(label: '收入', value: moneyText(snapshot.income)),
              _Metric(label: '净支出', value: moneyText(snapshot.netExpense)),
              _Metric(label: '现金流', value: moneyText(snapshot.cashFlow)),
              _Metric(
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

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});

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

String _date(DateTime value) =>
    '${value.year}-${value.month.toString().padLeft(2, '0')}-'
    '${value.day.toString().padLeft(2, '0')}';
