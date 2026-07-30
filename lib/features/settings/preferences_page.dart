import 'package:flutter/material.dart';
import '../../core/qinghe_icons.dart';

import '../../models/entities.dart';
import '../../state/ledger_scope.dart';
import '../../widgets/qinghe_widgets.dart';
import 'accounting_period_settings_page.dart';

import '../../core/qinghe_motion.dart';
class PreferencesPage extends StatelessWidget {
  const PreferencesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final expenseCategories = store.categories
        .where((category) => category.type == EntryType.expense)
        .toList();
    final incomeCategories = store.categories
        .where((category) => category.type == EntryType.income)
        .toList();

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: const Text(
          '记账与分析偏好',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 120),
        children: [
          const SectionHeader('快速记账默认值'),
          GlassPanel(
            child: Column(
              children: [
                SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: 'expense', label: Text('默认支出')),
                    ButtonSegment(value: 'income', label: Text('默认收入')),
                  ],
                  selected: {store.defaultEntryType},
                  onSelectionChanged: (values) => store.updatePreferences(
                    defaultEntryType: values.first,
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                borderRadius: BorderRadius.circular(18),
                  value: store.wallets.any(
                    (wallet) => wallet.id == store.defaultWalletId,
                  )
                      ? store.defaultWalletId
                      : null,
                  decoration: const InputDecoration(
                    labelText: '默认钱包',
                    prefixIcon: Icon(QingheIcons.account_balance_wallet_outlined),
                  ),
                  items: store.wallets
                      .map(
                        (wallet) => DropdownMenuItem(
                          value: wallet.id,
                          child: Text(wallet.name),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      store.updatePreferences(defaultWalletId: value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                borderRadius: BorderRadius.circular(18),
                  value: expenseCategories.any(
                    (category) =>
                        category.id == store.defaultExpenseCategoryId,
                  )
                      ? store.defaultExpenseCategoryId
                      : null,
                  decoration: const InputDecoration(
                    labelText: '默认支出分类',
                    prefixIcon: Icon(QingheIcons.north_east_rounded),
                  ),
                  items: expenseCategories
                      .map(
                        (category) => DropdownMenuItem(
                          value: category.id,
                          child: Text(category.name),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      store.updatePreferences(defaultExpenseCategoryId: value);
                    }
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                borderRadius: BorderRadius.circular(18),
                  value: incomeCategories.any(
                    (category) =>
                        category.id == store.defaultIncomeCategoryId,
                  )
                      ? store.defaultIncomeCategoryId
                      : null,
                  decoration: const InputDecoration(
                    labelText: '默认收入分类',
                    prefixIcon: Icon(QingheIcons.south_west_rounded),
                  ),
                  items: incomeCategories
                      .map(
                        (category) => DropdownMenuItem(
                          value: category.id,
                          child: Text(category.name),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      store.updatePreferences(defaultIncomeCategoryId: value);
                    }
                  },
                ),
              ],
            ),
          ),
          const SectionHeader('分析默认口径'),
          GlassPanel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(QingheIcons.calendar_month_outlined),
                  title: const Text('账期与季度'),
                  subtitle: Text(
                    store.useCustomAccountingCalendar
                        ? '每月${store.accountingCycleStartDay}日开始 · ${store.fiscalYearStartMonth}月为第一季度起始月'
                        : '使用自然月、自然季度与自然年',
                  ),
                  trailing: const Icon(QingheIcons.chevron_right, size: 18),
                  onTap: () => Navigator.push(
                    context,
                    QinghePageRoute(
                      builder: (_) => const AccountingPeriodSettingsPage(),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(QingheIcons.date_range_outlined),
                  title: const Text('高级分析默认范围'),
                  subtitle: Text('${store.analyticsRangeDays} 天'),
                  trailing: DropdownButton<int>(
                    borderRadius: BorderRadius.circular(18),
                    value: store.analyticsRangeDays,
                    underline: const SizedBox.shrink(),
                    items: const [
                      DropdownMenuItem(value: 30, child: Text('30天')),
                      DropdownMenuItem(value: 90, child: Text('90天')),
                      DropdownMenuItem(value: 180, child: Text('180天')),
                      DropdownMenuItem(value: 365, child: Text('365天')),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        store.updatePreferences(analyticsRangeDays: value);
                      }
                    },
                  ),
                ),
                SwitchListTile(
                  secondary: const Icon(QingheIcons.request_quote_outlined),
                  title: const Text('分析默认使用净支出'),
                  subtitle: const Text('净支出 = 原始支出 − 已到账报销'),
                  value: store.analyticsUseNetExpense,
                  onChanged: (value) => store.updatePreferences(
                    analyticsUseNetExpense: value,
                  ),
                ),
                SwitchListTile(
                  secondary: const Icon(QingheIcons.monitor_heart_outlined),
                  title: const Text('显示财务健康分'),
                  subtitle: const Text('在分析和报告中展示综合评分'),
                  value: store.showHealthScore,
                  onChanged: (value) => store.updatePreferences(
                    showHealthScore: value,
                  ),
                ),
              ],
            ),
          ),
          const SectionHeader('金额与操作'),
          GlassPanel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(QingheIcons.money_outlined),
                  title: const Text('显示小数金额'),
                  subtitle: const Text('关闭后金额四舍五入显示为整数，不改变底层分值'),
                  value: store.showCents,
                  onChanged: (value) => store.updatePreferences(
                    showCents: value,
                  ),
                ),
                SwitchListTile(
                  secondary: const Icon(QingheIcons.warning_amber_rounded),
                  title: const Text('危险操作二次确认'),
                  subtitle: const Text('删除流水、报告或重置数据前显示确认框'),
                  value: store.confirmBeforeDelete,
                  onChanged: (value) => store.updatePreferences(
                    confirmBeforeDelete: value,
                  ),
                ),
              ],
            ),
          ),
          const SectionHeader('口径说明'),
          const GlassPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Explanation(
                  title: '默认值只影响新建流水',
                  detail: '编辑已有流水时仍以原记录的钱包、类型和分类为准。',
                ),
                _Explanation(
                  title: '显示设置不修改数据',
                  detail: '隐藏小数或金额仅改变界面展示，导出备份仍保存精确到分的整数。',
                ),
                _Explanation(
                  title: '分析范围可随时覆盖',
                  detail: '高级分析工作台仍可选择任意日期、钱包、分类和标签。',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Explanation extends StatelessWidget {
  const _Explanation({required this.title, required this.detail});

  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Padding(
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
}
