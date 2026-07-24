import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/qinghe_icons.dart';
import '../../models/entities.dart';
import '../../services/platform_storage.dart';
import '../../state/ledger_scope.dart';
import '../../widgets/qinghe_widgets.dart';
import '../analytics/analytics_charts.dart';
import 'report_detail_page.dart';

class ReportRevealPage extends StatefulWidget {
  const ReportRevealPage({super.key, required this.report});

  final ReportSnapshot report;

  @override
  State<ReportRevealPage> createState() => _ReportRevealPageState();
}

class _ReportRevealPageState extends State<ReportRevealPage> {
  final PageController controller = PageController();
  int page = 0;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final report = widget.report;
    final stats = report.extendedStats;
    final persona = stats['persona']?.toString() ?? '财务记录者';
    final topCategory = stats['topCategory'] is List
        ? (stats['topCategory'] as List)
        : const <dynamic>[];
    final peakDay = stats['peakDay'] is List
        ? (stats['peakDay'] as List)
        : const <dynamic>[];

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 10, 0),
              child: Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: (page + 1) / 4,
                        minHeight: 4,
                        backgroundColor: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  TextButton(
                    onPressed: _openDetail,
                    child: const Text('直接查看'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: controller,
                onPageChanged: (value) => setState(() => page = value),
                children: [
                  _RevealStage(
                    active: page == 0,
                    reducedMotion: store.reducedMotion,
                    icon: QingheIcons.lotus,
                    eyebrow: 'QINGHE FINANCIAL ARCHIVE',
                    title: '一段财务周期\n已经封存',
                    description:
                        '${_date(report.start)} 至 ${_date(report.end)}\n${_reportCode(report)}',
                    footer: report.title,
                  ),
                  _ResultStage(
                    active: page == 1,
                    reducedMotion: store.reducedMotion,
                    report: report,
                  ),
                  _StoryStage(
                    active: page == 2,
                    reducedMotion: store.reducedMotion,
                    persona: persona,
                    topCategory: topCategory,
                    peakDay: peakDay,
                    report: report,
                  ),
                  _CompleteStage(
                    active: page == 3,
                    reducedMotion: store.reducedMotion,
                    report: report,
                    onOpen: _openDetail,
                    onCopy: _copySummary,
                    onSave: _saveSummary,
                    onClose: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            if (page < 3)
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => controller.nextPage(
                      duration: store.reducedMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 320),
                      curve: Curves.easeOutCubic,
                    ),
                    icon: const Icon(QingheIcons.arrowRight, size: 18),
                    label: Text(page == 0 ? '开启本期回顾' : '继续'),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _openDetail() async {
    await Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ReportDetailPage(report: widget.report),
      ),
    );
  }

  Future<void> _copySummary() async {
    await Clipboard.setData(ClipboardData(text: _ceremonySummary(widget.report)));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('报告纪念摘要已复制')),
      );
    }
  }

  Future<void> _saveSummary() async {
    final report = widget.report;
    final uri = await PlatformStorage().exportText(
      data: _ceremonySummary(report),
      fileName: '${_reportCode(report)}.md',
      mimeType: 'text/markdown',
    );
    if (mounted && uri != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('报告纪念摘要已保存')),
      );
    }
  }
}

class _RevealStage extends StatelessWidget {
  const _RevealStage({
    required this.active,
    required this.reducedMotion,
    required this.icon,
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.footer,
  });

  final bool active;
  final bool reducedMotion;
  final IconData icon;
  final String eyebrow;
  final String title;
  final String description;
  final String footer;

  @override
  Widget build(BuildContext context) {
    return _AnimatedStage(
      active: active,
      reducedMotion: reducedMotion,
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 82,
              height: 82,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
              child: Icon(icon, size: 42),
            ),
            const SizedBox(height: 28),
            Text(
              eyebrow,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    letterSpacing: 1.6,
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                    height: 1.12,
                  ),
            ),
            const SizedBox(height: 18),
            Text(
              description,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 30),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
              child: Text(
                footer,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultStage extends StatelessWidget {
  const _ResultStage({
    required this.active,
    required this.reducedMotion,
    required this.report,
  });

  final bool active;
  final bool reducedMotion;
  final ReportSnapshot report;

  @override
  Widget build(BuildContext context) {
    final positive = report.cashFlow >= 0;
    final color = positive
        ? AnalyticsPalette.positive
        : AnalyticsPalette.expense;
    return _AnimatedStage(
      active: active,
      reducedMotion: reducedMotion,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 44, 24, 24),
        children: [
          Text(
            '本期最终结果',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          Text(
            positive ? '留下了净结余' : '出现了现金流缺口',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
          ),
          const SizedBox(height: 10),
          Center(
            child: MoneyText(
              report.cashFlow.abs(),
              style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w900,
                  ),
            ),
          ),
          const SizedBox(height: 26),
          GlassPanel(
            child: CashFlowBridgeChart(
              income: report.totalIncome,
              expense: report.totalExpense,
              reimbursed: report.reimbursedAmount,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _RevealMetric(
                  label: '净支出',
                  value: moneyText(report.netExpense),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _RevealMetric(
                  label: '储蓄率',
                  value: '${(report.savingsRate * 100).toStringAsFixed(1)}%',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _RevealMetric(
                  label: '健康分',
                  value: '${report.healthScore}',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StoryStage extends StatelessWidget {
  const _StoryStage({
    required this.active,
    required this.reducedMotion,
    required this.persona,
    required this.topCategory,
    required this.peakDay,
    required this.report,
  });

  final bool active;
  final bool reducedMotion;
  final String persona;
  final List<dynamic> topCategory;
  final List<dynamic> peakDay;
  final ReportSnapshot report;

  @override
  Widget build(BuildContext context) {
    return _AnimatedStage(
      active: active,
      reducedMotion: reducedMotion,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 42, 24, 24),
        children: [
          const Icon(QingheIcons.sparkle, size: 44),
          const SizedBox(height: 14),
          Text(
            '你的本期关键词',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
          ),
          const SizedBox(height: 24),
          _StoryTile(
            number: '01',
            title: persona,
            detail: '根据现金流、储蓄率和支出结构形成的本期画像。',
          ),
          _StoryTile(
            number: '02',
            title: topCategory.length >= 2
                ? '${topCategory.first} · ${moneyText((topCategory[1] as num?)?.toInt() ?? 0)}'
                : '本期分类仍较分散',
            detail: '分类金额使用报销后的净消耗；平台退款单独作为扣回展示。',
          ),
          _StoryTile(
            number: '03',
            title: peakDay.length >= 2
                ? '${peakDay.first} · ${moneyText((peakDay[1] as num?)?.toInt() ?? 0)}'
                : '没有明显的支出峰值日',
            detail: '峰值以每日净消耗计算，用于定位需要回看的消费日期。',
          ),
          _StoryTile(
            number: '04',
            title: '共记录 ${report.transactionCount} 笔流水',
            detail: '这份报告已冻结，不会随着后续流水修改而改变。',
          ),
        ],
      ),
    );
  }
}

class _CompleteStage extends StatelessWidget {
  const _CompleteStage({
    required this.active,
    required this.reducedMotion,
    required this.report,
    required this.onOpen,
    required this.onCopy,
    required this.onSave,
    required this.onClose,
  });

  final bool active;
  final bool reducedMotion;
  final ReportSnapshot report;
  final VoidCallback onOpen;
  final VoidCallback onCopy;
  final VoidCallback onSave;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return _AnimatedStage(
      active: active,
      reducedMotion: reducedMotion,
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                shape: BoxShape.circle,
                border: Border.all(
                  color: Theme.of(context).colorScheme.primary,
                  width: 2,
                ),
              ),
              child: const Icon(QingheIcons.verified, size: 48),
            ),
            const SizedBox(height: 24),
            Text(
              '报告已生成',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              '${_reportCode(report)}\n已保存到报告中心',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onOpen,
                icon: const Icon(QingheIcons.report),
                label: const Text('查看完整报告'),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onCopy,
                    icon: const Icon(QingheIcons.copy, size: 18),
                    label: const Text('复制摘要'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onSave,
                    icon: const Icon(QingheIcons.download, size: 18),
                    label: const Text('保存纪念卡'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: onClose,
              child: const Text('返回报告中心'),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnimatedStage extends StatelessWidget {
  const _AnimatedStage({
    required this.active,
    required this.reducedMotion,
    required this.child,
  });

  final bool active;
  final bool reducedMotion;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final duration = reducedMotion
        ? Duration.zero
        : const Duration(milliseconds: 420);
    return AnimatedOpacity(
      duration: duration,
      opacity: active ? 1 : .45,
      child: AnimatedScale(
        duration: duration,
        curve: Curves.easeOutCubic,
        scale: active ? 1 : .97,
        child: child,
      ),
    );
  }
}

class _RevealMetric extends StatelessWidget {
  const _RevealMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(
        children: [
          Text(label, style: Theme.of(context).textTheme.labelSmall),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }
}

class _StoryTile extends StatelessWidget {
  const _StoryTile({
    required this.number,
    required this.title,
    required this.detail,
  });

  final String number;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              number,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
                  const SizedBox(height: 4),
                  Text(detail, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _reportCode(ReportSnapshot report) {
  final date = report.generatedAt;
  final suffix = report.id.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
  final short = suffix.length <= 5 ? suffix : suffix.substring(suffix.length - 5);
  return 'QH-${date.year}${date.month.toString().padLeft(2, '0')}'
      '${date.day.toString().padLeft(2, '0')}-$short';
}

String _date(DateTime value) =>
    '${value.year}.${value.month.toString().padLeft(2, '0')}.'
    '${value.day.toString().padLeft(2, '0')}';


String _ceremonySummary(ReportSnapshot report) {
  final buffer = StringBuffer()
    ..writeln('# ${report.title}')
    ..writeln()
    ..writeln('报告编号：${_reportCode(report)}')
    ..writeln('周期：${_date(report.start)} — ${_date(report.end)}')
    ..writeln('生成时间：${report.generatedAt.toIso8601String()}')
    ..writeln()
    ..writeln('## 本期结果')
    ..writeln('- 普通收入：${moneyText(report.totalIncome)}')
    ..writeln('- 原始支出：${moneyText(report.totalExpense)}')
    ..writeln('- 报销与退款回收：${moneyText(report.reimbursedAmount)}')
    ..writeln('- 净支出：${moneyText(report.netExpense)}')
    ..writeln('- 实际现金流：${moneyText(report.cashFlow)}')
    ..writeln('- 储蓄率：${(report.savingsRate * 100).toStringAsFixed(1)}%')
    ..writeln('- 财务健康分：${report.healthScore}/100')
    ..writeln()
    ..writeln('这是一份由青荷记账冻结保存的周期报告快照。');
  return buffer.toString();
}
