import 'package:flutter/material.dart';

import '../../core/accounting_period.dart';
import '../../core/qinghe_icons.dart';
import '../../state/ledger_scope.dart';
import '../../widgets/qinghe_widgets.dart';

class AccountingPeriodSettingsPage extends StatelessWidget {
  const AccountingPeriodSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final enabled = store.useCustomAccountingCalendar;
    final now = DateTime.now();
    final month = AccountingPeriodBounds.resolve(
      date: now,
      unit: AccountingPeriodUnit.month,
      useCustomCalendar: enabled,
      cycleStartDay: store.accountingCycleStartDay,
      fiscalYearStartMonth: store.fiscalYearStartMonth,
    );
    final quarter = AccountingPeriodBounds.resolve(
      date: now,
      unit: AccountingPeriodUnit.quarter,
      useCustomCalendar: enabled,
      cycleStartDay: store.accountingCycleStartDay,
      fiscalYearStartMonth: store.fiscalYearStartMonth,
    );
    final year = AccountingPeriodBounds.resolve(
      date: now,
      unit: AccountingPeriodUnit.year,
      useCustomCalendar: enabled,
      cycleStartDay: store.accountingCycleStartDay,
      fiscalYearStartMonth: store.fiscalYearStartMonth,
    );

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: const Text(
          '账期与季度',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 120),
        children: [
          const SectionHeader('统计周期'),
          GlassPanel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(QingheIcons.date_range_outlined),
                  title: const Text('使用自定义账期'),
                  subtitle: const Text('月度、季度和年度从指定日期开始计算'),
                  value: enabled,
                  onChanged: (value) => store.updatePreferences(
                    useCustomAccountingCalendar: value,
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  enabled: enabled,
                  leading: const Icon(QingheIcons.calendar_today_outlined),
                  title: const Text('每月账期起始日'),
                  subtitle: const Text('限制在 1—28 日，避免不同月份日期缺失'),
                  trailing: _ValueWithChevron(
                    value: '每月${store.accountingCycleStartDay}日',
                  ),
                  onTap: enabled
                      ? () => _pickNumber(
                            context: context,
                            title: '选择每月账期起始日',
                            values: List<int>.generate(28, (index) => index + 1),
                            current: store.accountingCycleStartDay,
                            labelBuilder: (value) => '$value日',
                            onSelected: (value) => store.updatePreferences(
                              accountingCycleStartDay: value,
                            ),
                          )
                      : null,
                ),
                const Divider(height: 1),
                ListTile(
                  enabled: enabled,
                  leading: const Icon(QingheIcons.calendar_month_outlined),
                  title: const Text('财年与第一季度起始月'),
                  subtitle: const Text('其余季度每隔 3 个账期自动顺延'),
                  trailing: _ValueWithChevron(
                    value: '${store.fiscalYearStartMonth}月',
                  ),
                  onTap: enabled
                      ? () => _pickNumber(
                            context: context,
                            title: '选择第一季度起始月',
                            values: List<int>.generate(12, (index) => index + 1),
                            current: store.fiscalYearStartMonth,
                            labelBuilder: (value) => '$value月',
                            onSelected: (value) => store.updatePreferences(
                              fiscalYearStartMonth: value,
                            ),
                          )
                      : null,
                ),
              ],
            ),
          ),
          const SectionHeader('当前周期预览'),
          GlassPanel(
            child: Column(
              children: [
                _PeriodPreviewRow(
                  icon: QingheIcons.calendar_today_outlined,
                  title: '月度',
                  label: month.label,
                  range: _range(month.start, month.end),
                ),
                const Divider(height: 22),
                _PeriodPreviewRow(
                  icon: QingheIcons.donut,
                  title: '季度',
                  label: quarter.label,
                  range: _range(quarter.start, quarter.end),
                ),
                const Divider(height: 22),
                _PeriodPreviewRow(
                  icon: QingheIcons.assessment_outlined,
                  title: '年度',
                  label: year.label,
                  range: _range(year.start, year.end),
                ),
              ],
            ),
          ),
          const SectionHeader('应用范围'),
          const GlassPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Explanation(
                  title: '分析页',
                  detail: '月度、季度、年度切换以及左右翻页都会使用这里的账期。',
                ),
                _Explanation(
                  title: '首页与预算页',
                  detail: '本期收入、支出、现金流和预算统计会跟随同一套周期。',
                ),
                _Explanation(
                  title: '自选时间段不受影响',
                  detail: '手动选择开始与结束日期时，始终以你选择的具体日期为准。',
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: enabled ||
                    store.accountingCycleStartDay != 1 ||
                    store.fiscalYearStartMonth != 1
                ? () => store.updatePreferences(
                      useCustomAccountingCalendar: false,
                      accountingCycleStartDay: 1,
                      fiscalYearStartMonth: 1,
                    )
                : null,
            icon: const Icon(QingheIcons.restart_alt_rounded),
            label: const Text('恢复自然月与自然季度'),
          ),
        ],
      ),
    );
  }

  static Future<void> _pickNumber({
    required BuildContext context,
    required String title,
    required List<int> values,
    required int current,
    required String Function(int value) labelBuilder,
    required ValueChanged<int> onSelected,
  }) async {
    final selected = await showModalBottomSheet<int>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(sheetContext).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 360),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: values.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final value = values[index];
                    return ListTile(
                      title: Text(labelBuilder(value)),
                      trailing: value == current
                          ? Icon(
                              QingheIcons.check,
                              color: Theme.of(context).colorScheme.primary,
                            )
                          : null,
                      onTap: () => Navigator.pop(context, value),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (selected != null) onSelected(selected);
  }

  static String _range(DateTime start, DateTime end) =>
      '${_date(start)} — ${_date(end)}';

  static String _date(DateTime value) =>
      '${value.year}.${value.month.toString().padLeft(2, '0')}.${value.day.toString().padLeft(2, '0')}';
}

class _ValueWithChevron extends StatelessWidget {
  const _ValueWithChevron({required this.value});

  final String value;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(width: 5),
          const Icon(QingheIcons.chevron_right, size: 17),
        ],
      );
}

class _PeriodPreviewRow extends StatelessWidget {
  const _PeriodPreviewRow({
    required this.icon,
    required this.title,
    required this.label,
    required this.range,
  });

  final IconData icon;
  final String title;
  final String label;
  final String range;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary.withValues(alpha: .1),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Icon(
              icon,
              size: 20,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(range, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ],
      );
}

class _Explanation extends StatelessWidget {
  const _Explanation({required this.title, required this.detail});

  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 3),
            Text(detail),
          ],
        ),
      );
}
