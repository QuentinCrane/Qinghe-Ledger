import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/qinghe_icons.dart';

import '../../models/entities.dart';
import '../../state/ledger_scope.dart';
import '../../state/ledger_store.dart';
import '../../widgets/qinghe_widgets.dart';

class DataHealthPage extends StatelessWidget {
  const DataHealthPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final audit = DataHealthAudit.fromStore(store);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: const Text(
          '数据健康与维护',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: '复制诊断信息',
            onPressed: () => _copyDiagnostic(context, audit),
            icon: const Icon(QingheIcons.content_copy_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 120),
        children: [
          _HealthHero(audit: audit),
          const SectionHeader('数据概览'),
          GridView.count(
            crossAxisCount: 2,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.54,
            physics: const NeverScrollableScrollPhysics(),
            shrinkWrap: true,
            children: [
              StatCard(
                label: '流水',
                value: '${audit.entryCount}',
                icon: QingheIcons.receipt_long_outlined,
              ),
              StatCard(
                label: '钱包',
                value: '${audit.walletCount}',
                icon: QingheIcons.account_balance_wallet_outlined,
              ),
              StatCard(
                label: '预算/模板',
                value: '${audit.budgetCount}/${audit.templateCount}',
                icon: QingheIcons.pie_chart_outline,
              ),
              StatCard(
                label: '备份体积',
                value: _formatBytes(audit.backupBytes),
                icon: QingheIcons.storage_outlined,
              ),
            ],
          ),
          const SectionHeader('一致性检查'),
          GlassPanel(
            padding: EdgeInsets.zero,
            child: Column(
              children: audit.checks.map((check) {
                return ListTile(
                  leading: Icon(
                    check.count == 0
                        ? QingheIcons.check_circle_outline
                        : QingheIcons.error_outline_rounded,
                    color: check.count == 0
                        ? const Color(0xFF2F9A78)
                        : Theme.of(context).colorScheme.error,
                  ),
                  title: Text(
                    check.title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(check.detail),
                  trailing: Text(
                    '${check.count}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                );
              }).toList(),
            ),
          ),
          const SectionHeader('维护工具'),
          GlassPanel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(QingheIcons.build_circle_outlined),
                  title: const Text('修复悬空引用'),
                  subtitle: const Text('清理不存在的钱包、预算、小项和分类引用'),
                  trailing: const Icon(QingheIcons.chevron_right_rounded),
                  onTap: () => _repair(context),
                ),
                ListTile(
                  leading: const Icon(QingheIcons.copy_all_outlined),
                  title: const Text('清理完全重复流水'),
                  subtitle: Text('当前检测到 ${audit.exactDuplicates} 条'),
                  trailing: const Icon(QingheIcons.chevron_right_rounded),
                  onTap: audit.exactDuplicates == 0
                      ? null
                      : () => _removeDuplicates(context),
                ),
                ListTile(
                  leading: const Icon(QingheIcons.income),
                  title: const Text('修复支付宝投资收益方向'),
                  subtitle: Text(
                    audit.alipayIncomeDirectionCandidates == 0
                        ? '未发现需要修复的旧版支付宝收益记录'
                        : '发现 ${audit.alipayIncomeDirectionCandidates} 条可能被保存为支出的余额宝/基金收益',
                  ),
                  trailing: const Icon(QingheIcons.chevron_right_rounded),
                  onTap: audit.alipayIncomeDirectionCandidates == 0
                      ? null
                      : () => _repairAlipayIncomeDirection(context),
                ),
                ListTile(
                  leading: const Icon(QingheIcons.file_upload_outlined),
                  title: const Text('立即导出完整备份'),
                  subtitle: const Text('维护前建议先保存一份 .qinghe 完整备份'),
                  trailing: const Icon(QingheIcons.chevron_right_rounded),
                  onTap: () => _export(context),
                ),
              ],
            ),
          ),
          const SectionHeader('时间覆盖'),
          GlassPanel(
            child: audit.firstEntryDate == null
                ? const Center(child: Text('暂无流水数据'))
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_date(audit.firstEntryDate!)} 至 ${_date(audit.lastEntryDate!)}',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '覆盖 ${audit.coverageDays} 天 · '
                        '有流水 ${audit.activeDays} 天 · '
                        '记录密度 ${(audit.recordingDensity * 100).toStringAsFixed(1)}%',
                      ),
                    ],
                  ),
          ),
          const SectionHeader('注意事项'),
          const GlassPanel(
            child: Text(
              '数据健康检查不会把“金额较高”“未来日期”直接判定为错误，因为它们可能是有效记录。'
              '自动修复只处理明确失效的引用；重复流水清理需要单独确认，并会同步回滚钱包、预算和报销影响。',
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _copyDiagnostic(
    BuildContext context,
    DataHealthAudit audit,
  ) async {
    final text = <String>[
      '青荷记账数据诊断',
      '生成时间：${DateTime.now().toIso8601String()}',
      '流水：${audit.entryCount}',
      '钱包：${audit.walletCount}',
      '预算：${audit.budgetCount}',
      '报告：${audit.reportCount}',
      '备份体积：${audit.backupBytes} bytes',
      ...audit.checks.map((check) => '${check.title}：${check.count}'),
    ].join('\n');
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('诊断信息已复制')),
      );
    }
  }

  Future<void> _repair(BuildContext context) async {
    final store = LedgerScope.read(context);
    await store.repairReferencesAndPersist();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('引用检查与修复已完成')),
      );
    }
  }

  Future<void> _removeDuplicates(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('清理完全重复流水？'),
        content: const Text(
          '仅删除类型、钱包、金额、日期时间、备注、分类和预算引用完全一致的后续记录。'
          '钱包余额、预算占用和报销回流会同步回滚。建议先导出备份。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('开始清理'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final count = await LedgerScope.read(context).removeExactDuplicateEntries();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('已清理 $count 条完全重复流水')),
      );
    }
  }

  Future<void> _repairAlipayIncomeDirection(
    BuildContext context,
  ) async {
    final store = LedgerScope.read(context);
    final count = store.alipayInvestmentIncomeRepairCount;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('修复支付宝收益方向？'),
        content: Text(
          '将把 $count 条旧版导入中被标成“不计收支/支出”的余额宝或货币基金收益改为投资收入。'
          '账户互转、自动转入和退款不会被修改；钱包余额也不会变化。建议先导出备份。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('确认修复'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final repaired = await store.repairAlipayInvestmentIncomeDirections();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('已修复 $repaired 条支付宝投资收益流水')),
      );
    }
  }

  Future<void> _export(BuildContext context) async {
    try {
      final exported = await LedgerScope.read(context).exportToFile();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(exported ? '备份已导出' : '已取消')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('导出失败：$error')),
        );
      }
    }
  }
}

class DataHealthAudit {
  const DataHealthAudit({
    required this.entryCount,
    required this.walletCount,
    required this.budgetCount,
    required this.templateCount,
    required this.reportCount,
    required this.backupBytes,
    required this.checks,
    required this.exactDuplicates,
    required this.alipayIncomeDirectionCandidates,
    required this.firstEntryDate,
    required this.lastEntryDate,
    required this.coverageDays,
    required this.activeDays,
  });

  final int entryCount;
  final int walletCount;
  final int budgetCount;
  final int templateCount;
  final int reportCount;
  final int backupBytes;
  final List<DataCheck> checks;
  final int exactDuplicates;
  final int alipayIncomeDirectionCandidates;
  final DateTime? firstEntryDate;
  final DateTime? lastEntryDate;
  final int coverageDays;
  final int activeDays;

  int get issueCount => checks.fold<int>(0, (sum, check) => sum + check.count);

  double get recordingDensity =>
      coverageDays <= 0 ? 0 : activeDays / coverageDays;

  factory DataHealthAudit.fromStore(LedgerStore store) {
    final walletIds = store.wallets.map((item) => item.id).toSet();
    final categoryIds = store.categories.map((item) => item.id).toSet();
    final budgetIds = store.budgets.map((item) => item.id).toSet();
    final itemIds = store.budgetItems.map((item) => item.id).toSet();

    final orphanWallet = store.entries
        .where((entry) => !walletIds.contains(entry.walletId))
        .length;
    final orphanCategory = store.entries
        .where((entry) => !categoryIds.contains(entry.categoryId))
        .length;
    final orphanBudget = store.entries
        .where(
          (entry) => entry.budgetId != null && !budgetIds.contains(entry.budgetId),
        )
        .length;
    final orphanItem = store.entries
        .where(
          (entry) =>
              entry.budgetItemId != null && !itemIds.contains(entry.budgetItemId),
        )
        .length;
    final invalidAmount = store.entries.where((entry) => entry.amount <= 0).length;
    final invalidReimbursement = store.entries.where((entry) {
      if (entry.type == EntryType.income) {
        return entry.reimbursementExpected != 0 || entry.reimbursedAmount != 0;
      }
      return entry.reimbursementExpected < entry.reimbursedAmount ||
          entry.reimbursementExpected > entry.amount ||
          (entry.reimburseWalletId != null &&
              !walletIds.contains(entry.reimburseWalletId));
    }).length;
    final futureEntries = store.entries
        .where((entry) => entry.date.isAfter(DateTime.now()))
        .length;
    final invalidReports = store.reports
        .where((report) => report.end.isBefore(report.start))
        .length;
    final duplicateCount = _duplicateCount(store.entries);

    final dates = store.entries.map((entry) => entry.date).toList()..sort();
    final first = dates.isEmpty ? null : dates.first;
    final last = dates.isEmpty ? null : dates.last;
    final coverage = first == null || last == null
        ? 0
        : DateTime(last.year, last.month, last.day)
                .difference(DateTime(first.year, first.month, first.day))
                .inDays +
            1;
    final activeDays = store.entries
        .map(
          (entry) => '${entry.date.year}-${entry.date.month}-${entry.date.day}',
        )
        .toSet()
        .length;

    return DataHealthAudit(
      entryCount: store.entries.length,
      walletCount: store.wallets.length,
      budgetCount: store.budgets.length,
      templateCount: store.budgetTemplates.length,
      reportCount: store.reports.length,
      backupBytes: utf8.encode(store.exportJson()).length,
      exactDuplicates: duplicateCount,
      alipayIncomeDirectionCandidates:
          store.alipayInvestmentIncomeRepairCount,
      firstEntryDate: first,
      lastEntryDate: last,
      coverageDays: coverage,
      activeDays: activeDays,
      checks: [
        DataCheck(
          title: '钱包引用失效',
          count: orphanWallet,
          detail: '流水引用了已经不存在的钱包。',
        ),
        DataCheck(
          title: '分类引用失效',
          count: orphanCategory,
          detail: '流水引用了已经不存在的分类。',
        ),
        DataCheck(
          title: '预算引用失效',
          count: orphanBudget + orphanItem,
          detail: '流水引用了已经不存在的预算或预算小项。',
        ),
        DataCheck(
          title: '报销字段异常',
          count: invalidReimbursement,
          detail: '报销金额、状态或到账钱包不符合账务约束。',
        ),
        DataCheck(
          title: '非正金额流水',
          count: invalidAmount,
          detail: '流水金额应当大于零。',
        ),
        DataCheck(
          title: '完全重复流水',
          count: duplicateCount,
          detail: '关键字段完全一致，可能由重复导入或重复点击产生。',
        ),
        DataCheck(
          title: '支付宝收益方向待修复',
          count: store.alipayInvestmentIncomeRepairCount,
          detail: '旧版导入可能把支付宝标为“不计收支”的余额宝收益显示成支出。',
        ),
        DataCheck(
          title: '未来日期流水',
          count: futureEntries,
          detail: '可能是计划记录，也可能是日期误选，需要人工确认。',
        ),
        DataCheck(
          title: '报告日期异常',
          count: invalidReports,
          detail: '报告结束日期早于开始日期。',
        ),
      ],
    );
  }

  static int _duplicateCount(List<LedgerEntry> entries) {
    final seen = <String>{};
    var duplicates = 0;
    for (final entry in [...entries]
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt))) {
      final key = '${entry.type.name}|${entry.walletId}|${entry.amount}|'
          '${entry.date.toIso8601String()}|${entry.description.trim().toLowerCase()}|'
          '${entry.categoryId}|${entry.budgetId}|${entry.budgetItemId}';
      if (!seen.add(key)) duplicates += 1;
    }
    return duplicates;
  }
}

class DataCheck {
  const DataCheck({
    required this.title,
    required this.count,
    required this.detail,
  });

  final String title;
  final int count;
  final String detail;
}

class _HealthHero extends StatelessWidget {
  const _HealthHero({required this.audit});

  final DataHealthAudit audit;

  @override
  Widget build(BuildContext context) {
    final healthy = audit.issueCount == 0;
    final color = healthy
        ? const Color(0xFF2F9A78)
        : Theme.of(context).colorScheme.error;
    return GlassPanel(
      radius: 30,
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: color.withValues(alpha: .12),
            child: Icon(
              healthy ? QingheIcons.verified_rounded : QingheIcons.health_and_safety_outlined,
              color: color,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  healthy ? '数据结构健康' : '发现 ${audit.issueCount} 个检查项',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  healthy
                      ? '当前未检测到明确的一致性错误。'
                      : '先导出备份，再根据检查结果修复或人工确认。',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

String _formatBytes(int value) {
  if (value < 1024) return '$value B';
  if (value < 1024 * 1024) return '${(value / 1024).toStringAsFixed(1)} KB';
  return '${(value / 1024 / 1024).toStringAsFixed(2)} MB';
}

String _date(DateTime value) =>
    '${value.year}-${value.month.toString().padLeft(2, '0')}-'
    '${value.day.toString().padLeft(2, '0')}';
