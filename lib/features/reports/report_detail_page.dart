import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/qinghe_icons.dart';

import '../../models/entities.dart';
import '../../services/platform_storage.dart';
import '../../state/ledger_scope.dart';
import '../../state/ledger_store.dart';
import '../../widgets/qinghe_widgets.dart';
import '../analytics/analytics_charts.dart';
import '../analytics/domain/analytics_engine.dart';

class ReportDetailPage extends StatelessWidget {
  const ReportDetailPage({
    super.key,
    required this.report,
  });

  final ReportSnapshot report;

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final stats = report.extendedStats;
    final sections = _stringList(stats['includedSections']).toSet();
    bool enabled(String key) => sections.isEmpty || sections.contains(key);
    final categories = _categoryAnalytics(store, report);
    final series = _trendSeries(report);
    final compare = _map(stats['compare']);
    final delta = _map(compare['delta']);
    final breakdown = _mapList(stats['healthBreakdown']);
    final recommendations = _stringList(stats['recommendations']);
    final sources = _mapList(stats['sourceData']);
    final expenseReimbursementAmount =
        (stats['expenseReimbursementAmount'] as num?)?.toInt() ??
            report.reimbursedAmount;
    final refundAmount = (stats['refundAmount'] as num?)?.toInt() ?? 0;
    final note = stats['note']?.toString().trim() ?? '';
    final topCategory = _list(stats['topCategory']);
    final peakDay = _list(stats['peakDay']);
    final persona = stats['persona']?.toString();
    final peakHour = stats['peakHourStr']?.toString();

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: const Text(
          '报告详情',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            tooltip: '复制 Markdown 摘要',
            onPressed: () => _copyMarkdown(context, categories),
            icon: const Icon(QingheIcons.content_copy_outlined),
          ),
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'save_markdown') {
                await _saveMarkdown(context, categories);
              } else if (value == 'delete') {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    title: const Text('删除报告？'),
                    content: const Text('报告快照删除后无法恢复，但不会影响原始流水。'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext, false),
                        child: const Text('取消'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(dialogContext, true),
                        child: const Text('删除'),
                      ),
                    ],
                  ),
                );
                if (confirmed == true && context.mounted) {
                  await LedgerScope.read(context).deleteReport(report.id);
                  if (context.mounted) Navigator.pop(context);
                }
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'save_markdown',
                child: Text('保存 Markdown 文件'),
              ),
              PopupMenuDivider(),
              PopupMenuItem(value: 'delete', child: Text('删除报告')),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
        children: [
          if (store.reportIsStale(report)) ...[
            GlassPanel(
              child: Row(
                children: [
                  Icon(Icons.warning_amber_rounded,
                      color: Theme.of(context).colorScheme.error),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text('报告生成后账本数据发生过变化，当前内容是冻结快照，请重新生成。'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          _ReportCover(
            report: report,
            showHealthScore: store.showHealthScore,
          ),
          const SizedBox(height: 12),
          _ReportHighlights(
            report: report,
            persona: persona,
            topCategory: topCategory,
            peakDay: peakDay,
          ),
          if (note.isNotEmpty) ...[
            const SectionHeader('复盘备注'),
            GlassPanel(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(QingheIcons.edit_note_rounded),
                  const SizedBox(width: 12),
                  Expanded(child: Text(note)),
                ],
              ),
            ),
          ],
          if (enabled('overview')) ...[
            const SectionHeader('核心指标'),
            GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.54,
              physics: const NeverScrollableScrollPhysics(),
              shrinkWrap: true,
              children: [
                StatCard(
                  label: '原始支出',
                  value: moneyText(report.totalExpense),
                  icon: QingheIcons.north_east_rounded,
                  color: AnalyticsPalette.expense,
                ),
                StatCard(
                  label: '报销/退款扣回',
                  value: moneyText(report.reimbursedAmount),
                  icon: QingheIcons.replay_rounded,
                  color: AnalyticsPalette.reimbursement,
                ),
                StatCard(
                  label: '净支出',
                  value: moneyText(report.netExpense),
                  icon: QingheIcons.calculate_outlined,
                ),
                StatCard(
                  label: '收入',
                  value: moneyText(report.totalIncome),
                  icon: QingheIcons.south_west_rounded,
                  color: AnalyticsPalette.income,
                ),
              ],
            ),
            if (expenseReimbursementAmount > 0 || refundAmount > 0) ...[
              const SizedBox(height: 12),
              GlassPanel(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    if (expenseReimbursementAmount > 0)
                      ListTile(
                        leading:
                            const Icon(QingheIcons.business_center_outlined),
                        title: const Text('应用内报销扣回'),
                        trailing: Text(
                          moneyText(expenseReimbursementAmount),
                          style: const TextStyle(fontWeight: FontWeight.w900),
                        ),
                      ),
                    if (refundAmount > 0)
                      ListTile(
                        leading:
                            const Icon(QingheIcons.currency_exchange_rounded),
                        title: const Text('微信 / 支付宝退款'),
                        trailing: Text(
                          moneyText(refundAmount),
                          style: const TextStyle(fontWeight: FontWeight.w900),
                        ),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            GlassPanel(
              child: CashFlowBridgeChart(
                income: report.totalIncome,
                expense: report.totalExpense,
                reimbursed: report.reimbursedAmount,
              ),
            ),
          ],
          if (enabled('trend') && series.isNotEmpty) ...[
            const SectionHeader('趋势变化'),
            GlassPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '报告生成时冻结的区间趋势',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  InteractiveTrendChart(series: series, height: 255),
                  const SizedBox(height: 14),
                  CumulativeCashFlowChart(series: series, height: 190),
                ],
              ),
            ),
          ],
          if (enabled('category')) ...[
            SectionHeader(
              refundAmount > 0 ? '分类净消耗' : '分类结构',
            ),
            if (refundAmount > 0) ...[
              GlassPanel(
                padding: const EdgeInsets.all(13),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(QingheIcons.info, size: 19),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '分类金额已扣除应用内报销。平台退款 ${moneyText(refundAmount)} 无法可靠归属到原消费分类，因此在总净支出中单独扣回，不按比例分摊。',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (categories.isEmpty)
              const GlassPanel(child: Center(child: Text('报告区间暂无分类支出')))
            else ...[
              GlassPanel(
                child: DonutBreakdownChart(items: categories, height: 230),
              ),
              const SizedBox(height: 12),
              _CategoryList(items: categories),
            ],
          ],
          if (sources.isNotEmpty) ...[
            const SectionHeader('流水来源构成'),
            _SourceBreakdown(items: sources),
          ],
          if (enabled('comparison')) ...[
            const SectionHeader('周期对比'),
            _ComparisonPanel(delta: delta),
          ],
          if (enabled('health') && store.showHealthScore) ...[
            const SectionHeader('财务健康'),
            _HealthPanel(report: report, breakdown: breakdown),
          ],
          if (topCategory.isNotEmpty ||
              peakDay.isNotEmpty ||
              persona != null ||
              peakHour != null) ...[
            const SectionHeader('行为画像'),
            GlassPanel(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  if (persona != null)
                    ListTile(
                      leading: const Icon(QingheIcons.psychology_alt_outlined),
                      title: const Text('本期画像'),
                      trailing: Text(
                        persona,
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  if (topCategory.length >= 2)
                    ListTile(
                      leading: const Icon(QingheIcons.category_outlined),
                      title: const Text('最高净支出分类'),
                      subtitle: Text(topCategory.first.toString()),
                      trailing: Text(
                        moneyText((topCategory[1] as num?)?.toInt() ?? 0),
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  if (peakDay.length >= 2)
                    ListTile(
                      leading: const Icon(QingheIcons.event_busy_outlined),
                      title: const Text('支出峰值日'),
                      subtitle: Text(peakDay.first.toString()),
                      trailing: Text(
                        moneyText((peakDay[1] as num?)?.toInt() ?? 0),
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  if (peakHour != null)
                    ListTile(
                      leading: const Icon(QingheIcons.schedule_outlined),
                      title: const Text('高频支出时段'),
                      trailing: Text(
                        peakHour,
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                ],
              ),
            ),
          ],
          if (enabled('risk')) ...[
            const SectionHeader('风险与建议'),
            _Recommendations(
              report: report,
              recommendations: recommendations,
              categories: categories,
            ),
          ],
          const SizedBox(height: 18),
          Center(
            child: Text(
              '报告生成于 ${_dateTime(report.generatedAt)} · 快照不会随流水修改自动变化',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _copyMarkdown(
    BuildContext context,
    List<CategoryAnalytics> categories,
  ) async {
    await Clipboard.setData(ClipboardData(text: _markdown(categories)));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Markdown 报告已复制')),
      );
    }
  }

  Future<void> _saveMarkdown(
    BuildContext context,
    List<CategoryAnalytics> categories,
  ) async {
    final safeTitle = report.title
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
        .replaceAll(RegExp(r'\s+'), '-');
    final uri = await PlatformStorage().exportText(
      data: _markdown(categories),
      fileName: '${safeTitle.isEmpty ? 'qinghe-report' : safeTitle}.md',
      mimeType: 'text/markdown',
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(uri == null ? '已取消保存' : 'Markdown 报告已保存')),
      );
    }
  }

  String _markdown(List<CategoryAnalytics> categories) {
    final stats = report.extendedStats;
    final note = stats['note']?.toString().trim() ?? '';
    final recommendations = _stringList(stats['recommendations']);
    final sources = _mapList(stats['sourceData']);
    final expenseReimbursementAmount =
        (stats['expenseReimbursementAmount'] as num?)?.toInt() ??
            report.reimbursedAmount;
    final refundAmount = (stats['refundAmount'] as num?)?.toInt() ?? 0;
    final buffer = StringBuffer()
      ..writeln('# ${report.title}')
      ..writeln()
      ..writeln('- 区间：${_date(report.start)} 至 ${_date(report.end)}')
      ..writeln('- 生成时间：${_dateTime(report.generatedAt)}')
      ..writeln('- 流水笔数：${report.transactionCount}')
      ..writeln()
      ..writeln('## 核心指标')
      ..writeln()
      ..writeln('- 原始支出：${moneyText(report.totalExpense)}')
      ..writeln('- 报销/退款扣回：${moneyText(report.reimbursedAmount)}')
      ..writeln('- 其中应用内报销：${moneyText(expenseReimbursementAmount)}')
      ..writeln('- 其中平台退款：${moneyText(refundAmount)}')
      ..writeln('- 净支出：${moneyText(report.netExpense)}')
      ..writeln('- 收入：${moneyText(report.totalIncome)}')
      ..writeln('- 现金流：${moneyText(report.cashFlow)}')
      ..writeln('- 储蓄率：${report.savingsRateDisplay}')
      ..writeln('- 健康分：${report.healthScore}/100');
    if (sources.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('## 流水来源构成')
        ..writeln();
      for (final item in sources) {
        buffer.writeln(
          '- ${item['label'] ?? item['source']}：净支出 ${moneyText((item['netExpense'] as num?)?.toInt() ?? 0)}，收入 ${moneyText((item['income'] as num?)?.toInt() ?? 0)}，${(item['count'] as num?)?.toInt() ?? 0} 笔',
        );
      }
    }
    if (categories.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('## 分类构成')
        ..writeln();
      for (final item in categories.take(10)) {
        buffer.writeln('- ${item.name}：${moneyText(item.amount)}');
      }
    }
    if (note.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('## 复盘备注')
        ..writeln()
        ..writeln(note);
    }
    if (recommendations.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('## 风险与建议')
        ..writeln();
      for (final item in recommendations) {
        buffer.writeln('- $item');
      }
    }
    return buffer.toString();
  }
}

class _SourceBreakdown extends StatelessWidget {
  const _SourceBreakdown({required this.items});

  final List<Map<String, dynamic>> items;

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      padding: EdgeInsets.zero,
      child: Column(
        children: items.map((item) {
          final label =
              item['label']?.toString() ?? item['source']?.toString() ?? '未知来源';
          final netExpense = (item['netExpense'] as num?)?.toInt() ?? 0;
          final income = (item['income'] as num?)?.toInt() ?? 0;
          final count = (item['count'] as num?)?.toInt() ?? 0;
          final source = item['source']?.toString() ?? 'manual';
          final icon = switch (source) {
            'wechat' => QingheIcons.chat_bubble_outline_rounded,
            'alipay' => QingheIcons.account_balance_wallet_outlined,
            _ => QingheIcons.edit_note_rounded,
          };
          return ListTile(
            leading: Icon(icon),
            title: Text(label),
            subtitle: Text('$count 笔 · 收入 ${moneyText(income)}'),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text('净支出', style: TextStyle(fontSize: 11)),
                Text(
                  moneyText(netExpense),
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _ReportCover extends StatelessWidget {
  const _ReportCover({
    required this.report,
    required this.showHealthScore,
  });

  final ReportSnapshot report;
  final bool showHealthScore;

  @override
  Widget build(BuildContext context) {
    final positive = report.cashFlow >= 0;
    final color =
        positive ? AnalyticsPalette.positive : AnalyticsPalette.expense;
    return GlassPanel(
      radius: 30,
      padding: const EdgeInsets.all(20),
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
                  _typeLabel(report.reportType),
                  style: TextStyle(color: color, fontWeight: FontWeight.w900),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  '已封存',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              const Spacer(),
              if (showHealthScore) _HealthBadge(score: report.healthScore),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            report.title,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  letterSpacing: -.5,
                ),
          ),
          const SizedBox(height: 6),
          Text('${_date(report.start)} 至 ${_date(report.end)}'),
          const SizedBox(height: 7),
          Text(
            '${_reportCode(report)} · ${_dateTime(report.generatedAt)} 生成',
            style: Theme.of(context).textTheme.labelSmall,
          ),
          const SizedBox(height: 18),
          Text(
            positive ? '区间净现金流' : '区间现金流缺口',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          MoneyText(
            report.cashFlow.abs(),
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w900,
                ),
          ),
        ],
      ),
    );
  }
}

class _ReportHighlights extends StatelessWidget {
  const _ReportHighlights({
    required this.report,
    required this.persona,
    required this.topCategory,
    required this.peakDay,
  });

  final ReportSnapshot report;
  final String? persona;
  final List<dynamic> topCategory;
  final List<dynamic> peakDay;

  @override
  Widget build(BuildContext context) {
    final items = <({IconData icon, String label, String value})>[
      (
        icon: QingheIcons.sparkle,
        label: '本期画像',
        value: persona ?? '财务记录者',
      ),
      (
        icon: QingheIcons.category,
        label: '主要分类',
        value: topCategory.length >= 2
            ? '${topCategory.first} · ${moneyText((topCategory[1] as num?)?.toInt() ?? 0)}'
            : '暂无明显集中分类',
      ),
      (
        icon: QingheIcons.calendar,
        label: '峰值日期',
        value: peakDay.length >= 2
            ? '${peakDay.first} · ${moneyText((peakDay[1] as num?)?.toInt() ?? 0)}'
            : '暂无明显峰值',
      ),
    ];
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(
        children: items.map((item) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(
              children: [
                Icon(item.icon, size: 19),
                const SizedBox(width: 10),
                SizedBox(
                  width: 66,
                  child: Text(
                    item.label,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ),
                Expanded(
                  child: Text(
                    item.value,
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w800),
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

class _HealthBadge extends StatelessWidget {
  const _HealthBadge({required this.score});

  final int score;

  @override
  Widget build(BuildContext context) {
    final color = score >= 75
        ? AnalyticsPalette.positive
        : score >= 55
            ? AnalyticsPalette.warning
            : AnalyticsPalette.expense;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '$score 分',
        style: TextStyle(color: color, fontWeight: FontWeight.w900),
      ),
    );
  }
}

class _CategoryList extends StatelessWidget {
  const _CategoryList({required this.items});

  final List<CategoryAnalytics> items;

  @override
  Widget build(BuildContext context) {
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
                        item.name,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                    Text('${(item.share * 100).toStringAsFixed(1)}%'),
                    const SizedBox(width: 10),
                    Text(
                      moneyText(item.amount),
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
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

class _ComparisonPanel extends StatelessWidget {
  const _ComparisonPanel({required this.delta});

  final Map<String, dynamic> delta;

  @override
  Widget build(BuildContext context) {
    if (delta.isEmpty) {
      return const GlassPanel(child: Center(child: Text('没有可用的上一周期对比数据')));
    }
    return GlassPanel(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          _DeltaTile(
            label: '净支出变化',
            value: (delta['totalSpent'] as num?)?.toInt() ?? 0,
            lowerIsBetter: true,
          ),
          _DeltaTile(
            label: '收入变化',
            value: (delta['totalIncome'] as num?)?.toInt() ?? 0,
          ),
          _DeltaTile(
            label: '现金流变化',
            value: (delta['net'] as num?)?.toInt() ?? 0,
          ),
          ListTile(
            leading: const Icon(QingheIcons.receipt_long_outlined),
            title: const Text('流水笔数变化'),
            trailing: Text(
              _signed((delta['transactionCount'] as num?)?.toInt() ?? 0),
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }
}

class _DeltaTile extends StatelessWidget {
  const _DeltaTile({
    required this.label,
    required this.value,
    this.lowerIsBetter = false,
  });

  final String label;
  final int value;
  final bool lowerIsBetter;

  @override
  Widget build(BuildContext context) {
    final favorable = lowerIsBetter ? value <= 0 : value >= 0;
    final color =
        favorable ? AnalyticsPalette.positive : AnalyticsPalette.expense;
    return ListTile(
      leading: Icon(
        value >= 0
            ? QingheIcons.trending_up_rounded
            : QingheIcons.trending_down_rounded,
        color: color,
      ),
      title: Text(label),
      trailing: Text(
        _signedMoney(value),
        style: TextStyle(color: color, fontWeight: FontWeight.w900),
      ),
    );
  }
}

class _HealthPanel extends StatelessWidget {
  const _HealthPanel({required this.report, required this.breakdown});

  final ReportSnapshot report;
  final List<Map<String, dynamic>> breakdown;

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      child: Column(
        children: [
          Row(
            children: [
              _HealthBadge(score: report.healthScore),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '储蓄率 ${report.savingsRateDisplay} · '
                  '${report.transactionCount} 笔流水',
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '健康分为启发式趋势分，不代表真实财务评级',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          if (breakdown.isNotEmpty) ...[
            const SizedBox(height: 18),
            ...breakdown.map((item) {
              final score = (item['score'] as num?)?.toDouble() ?? 0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item['label']?.toString() ?? '指标',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                        Text('${score.round()} / 100'),
                      ],
                    ),
                    const SizedBox(height: 7),
                    ProgressBar(value: (score / 100).clamp(0.0, 1.0)),
                    const SizedBox(height: 4),
                    Text(
                      item['detail']?.toString() ?? '',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

class _Recommendations extends StatelessWidget {
  const _Recommendations({
    required this.report,
    required this.recommendations,
    required this.categories,
  });

  final ReportSnapshot report;
  final List<String> recommendations;
  final List<CategoryAnalytics> categories;

  @override
  Widget build(BuildContext context) {
    final generated = recommendations.isNotEmpty
        ? recommendations
        : _fallbackRecommendations(report, categories);
    return GlassPanel(
      padding: EdgeInsets.zero,
      child: Column(
        children: generated.asMap().entries.map((entry) {
          return ListTile(
            leading: CircleAvatar(
              radius: 16,
              child: Text('${entry.key + 1}'),
            ),
            title: Text(entry.value),
          );
        }).toList(),
      ),
    );
  }
}

List<CategoryAnalytics> _categoryAnalytics(
  LedgerStore store,
  ReportSnapshot report,
) {
  final total =
      max(1, report.categoryTotals.values.fold<int>(0, (a, b) => a + b));
  final items = report.categoryTotals.entries.map((entry) {
    final category = store.categoryById(entry.key);
    return CategoryAnalytics(
      categoryId: entry.key,
      name: category?.name ?? '未知分类',
      amount: entry.value,
      previousAmount: 0,
      count: 0,
      share: entry.value / total,
      average: entry.value,
    );
  }).toList();
  items.sort((left, right) => right.amount.compareTo(left.amount));
  return items;
}

List<AnalyticsSeriesPoint> _trendSeries(ReportSnapshot report) {
  final detailed = _mapList(report.extendedStats['dailyDetailed']);
  if (detailed.isNotEmpty) {
    return detailed.map((item) {
      final date =
          DateTime.tryParse(item['date']?.toString() ?? '') ?? report.start;
      return AnalyticsSeriesPoint(
        start: date,
        end: DateTime(date.year, date.month, date.day, 23, 59, 59, 999),
        label: '${date.month}/${date.day}',
        expense: (item['expense'] as num?)?.toInt() ?? 0,
        income: (item['income'] as num?)?.toInt() ?? 0,
        reimbursed: ((item['reimbursed'] as num?)?.toInt() ?? 0) +
            ((item['refund'] as num?)?.toInt() ?? 0),
      );
    }).toList();
  }
  final legacy = _mapList(report.extendedStats['trendData']);
  return legacy.map((item) {
    final date =
        DateTime.tryParse(item['date']?.toString() ?? '') ?? report.start;
    return AnalyticsSeriesPoint(
      start: date,
      end: date,
      label: '${date.month}/${date.day}',
      expense: (item['amount'] as num?)?.toInt() ?? 0,
      income: 0,
      reimbursed: 0,
    );
  }).toList();
}

List<String> _fallbackRecommendations(
  ReportSnapshot report,
  List<CategoryAnalytics> categories,
) {
  final items = <String>[];
  if (report.cashFlow < 0) {
    items.add('下一周期优先修复现金流缺口，先处理可推迟或可替代的非必要支出。');
  } else if (report.savingsRateDefined && report.savingsRate >= .2) {
    items.add('本期储蓄率较稳健，可将一部分结余转入长期目标或应急储备。');
  } else {
    items.add('现金流为正但储蓄率仍有提升空间，可为收入设置固定结余比例。');
  }
  if (categories.isNotEmpty && report.netExpense > 0) {
    final top = categories.first;
    if (top.share >= .35) {
      items.add(
          '${top.name}占净支出的 ${(top.share * 100).toStringAsFixed(0)}%，建议拆分查看其中的固定与弹性部分。');
    }
  }
  if (report.reimbursedAmount > 0) {
    items.add('报告已按报销与支付平台退款扣减净支出，复盘时同时保留原始支出和净支出口径。');
  }
  items.add('把本报告备注中的异常背景保留下来，避免以后仅凭数字误判消费趋势。');
  return items;
}

List<dynamic> _list(dynamic value) => value is List ? value : const [];

List<String> _stringList(dynamic value) =>
    value is List ? value.map((item) => item.toString()).toList() : const [];

Map<String, dynamic> _map(dynamic value) =>
    value is Map ? value.cast<String, dynamic>() : const <String, dynamic>{};

List<Map<String, dynamic>> _mapList(dynamic value) => value is List
    ? value
        .whereType<Map>()
        .map((item) => item.cast<String, dynamic>())
        .toList()
    : const <Map<String, dynamic>>[];

String _typeLabel(String? value) => switch (value) {
      'month' => '月度报告',
      'quarter' => '季度报告',
      'year' => '年度报告',
      _ => '自定义报告',
    };

String _signed(int value) => value > 0 ? '+$value' : '$value';

String _signedMoney(int value) => value > 0
    ? '+${moneyText(value)}'
    : value < 0
        ? '-${moneyText(value.abs())}'
        : moneyText(0);

String _reportCode(ReportSnapshot report) {
  final date = report.generatedAt;
  final suffix = report.id.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
  final short =
      suffix.length <= 5 ? suffix : suffix.substring(suffix.length - 5);
  return 'QH-${date.year}${date.month.toString().padLeft(2, '0')}'
      '${date.day.toString().padLeft(2, '0')}-$short';
}

String _date(DateTime value) =>
    '${value.year}-${value.month.toString().padLeft(2, '0')}-'
    '${value.day.toString().padLeft(2, '0')}';

String _dateTime(DateTime value) =>
    '${_date(value)} ${value.hour.toString().padLeft(2, '0')}:'
    '${value.minute.toString().padLeft(2, '0')}';
