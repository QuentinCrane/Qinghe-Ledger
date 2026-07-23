import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/qinghe_icons.dart';
import '../../models/entities.dart';
import '../../services/platform_storage.dart';
import '../../state/ledger_scope.dart';
import '../../state/ledger_store.dart';
import '../../widgets/qinghe_widgets.dart';
import 'statement_import_service.dart';
import 'statement_models.dart';
import 'statement_parser.dart';

class StatementImportPage extends StatefulWidget {
  const StatementImportPage({super.key});

  @override
  State<StatementImportPage> createState() => _StatementImportPageState();
}

class _StatementImportPageState extends State<StatementImportPage> {
  final PlatformStorage _storage = PlatformStorage();
  final TextEditingController _tagController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  StatementSource _expectedSource = StatementSource.auto;
  StatementParseResult? _parsed;
  bool _loading = false;
  String? _walletId;
  bool _addPlatformTag = true;
  bool _addOriginalCategoryTag = true;
  bool _addPaymentMethodTag = false;
  bool _autoCategorize = true;
  bool _includeNeutral = false;
  bool _affectsBalance = false;
  DuplicatePolicy _duplicatePolicy = DuplicatePolicy.skip;
  String? _defaultExpenseCategoryId;
  String? _defaultIncomeCategoryId;
  final Set<String> _tags = {'外部账单'};
  String _rowFilter = 'all';
  DateTimeRange? _importDateRange;
  int _previewPage = 0;
  static const int _previewPageSize = 12;

  @override
  void dispose() {
    _tagController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final store = LedgerScope.of(context);
    _walletId ??= store.defaultWalletId ??
        (store.wallets.isEmpty ? null : store.wallets.first.id);
    _defaultExpenseCategoryId ??= store.defaultExpenseCategoryId ?? 'other';
    _defaultIncomeCategoryId ??= store.defaultIncomeCategoryId ?? 'other_income';
  }

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final parsed = _parsed;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text(
          '导入微信 / 支付宝流水',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
        children: [
          _introCard(),
          const SectionHeader('账单下载引导'),
          _guideCard(
            source: StatementSource.wechat,
            icon: QingheIcons.wechat,
            steps: const [
              '服务',
              '钱包',
              '账单',
              '更多（三个点）',
              '下载账单',
              '用于个人对账',
            ],
            format: '微信通常导出为 XLSX 文件，本应用会直接解析工作表。',
          ),
          const SizedBox(height: 12),
          _guideCard(
            source: StatementSource.alipay,
            icon: QingheIcons.wallet,
            steps: const [
              '我的',
              '账单',
              '更多（三个点）',
              '开具交易流水证明',
              '用于个人对账',
            ],
            format: '支付宝通常导出为 CSV 文件，支持 GB18030 与 UTF-8 编码。',
          ),
          const SectionHeader('选择来源并读取文件'),
          GlassPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: StatementSource.values.map((source) {
                    return ChoiceChip(
                      label: Text(source.label),
                      selected: _expectedSource == source,
                      onSelected: (_) => setState(() => _expectedSource = source),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: _loading ? null : _pickAndParse,
                  icon: _loading
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(QingheIcons.upload),
                  label: Text(_loading ? '正在解析文件…' : '选择 XLSX / CSV 流水文件'),
                ),
                const SizedBox(height: 8),
                Text(
                  '文件只在本机解析，不会上传网络。建议优先使用“自动识别”；来源选错时会阻止导入。',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          if (parsed != null) ...[
            const SectionHeader('解析结果'),
            _parseSummary(parsed),
            const SectionHeader('导入选项'),
            _optionsPanel(store, parsed),
            const SectionHeader('逐笔预览与分类'),
            _rowFilters(parsed),
            const SizedBox(height: 8),
            _rowPreview(store, parsed),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _loading ? null : () => _confirmImport(store, parsed),
              icon: const Icon(QingheIcons.check),
              label: const Text('确认导入所选流水'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _loading ? null : () => setState(() => _parsed = null),
              child: const Text('取消本次文件'),
            ),
          ],
          if (store.importBatches.isNotEmpty) ...[
            const SectionHeader('导入历史'),
            ...store.importBatches.map((batch) => _batchCard(store, batch)),
          ],
        ],
      ),
    );
  }

  Widget _introCard() {
    return GlassPanel(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              QingheIcons.analyticsSelected,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '把支付平台流水变成可分析账本',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17),
                ),
                SizedBox(height: 5),
                Text(
                  '导入后会进入交易列表、趋势、分类、钱包、标签、报告与高级分析。你可以在确认前逐笔取消、修改分类，并为整批流水附加标签。',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _guideCard({
    required StatementSource source,
    required IconData icon,
    required List<String> steps,
    required String format,
  }) {
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 8),
              Text(
                source.label,
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (var i = 0; i < steps.length; i++) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .primaryContainer
                        .withValues(alpha: .55),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text('${i + 1}. ${steps[i]}'),
                ),
                if (i != steps.length - 1)
                  const Icon(QingheIcons.next, size: 18),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Text(format, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }

  Widget _parseSummary(StatementParseResult parsed) {
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      parsed.fileName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                    Text('${parsed.source.label} · 表头位于第 ${parsed.headerRowIndex + 1} 行'),
                  ],
                ),
              ),
              Chip(label: Text('${parsed.validCount} 笔有效')),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _summaryChip('支出', parsed.expenseCount, QingheIcons.expense),
              _summaryChip('收入', parsed.incomeCount, QingheIcons.income),
              _summaryChip('退款', parsed.refundCount, QingheIcons.undo),
              _summaryChip('不计收支', parsed.neutralCount, QingheIcons.transfer),
            ],
          ),
          const Divider(height: 24),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              Text('有效支出 ${moneyText(parsed.expenseAmount)}'),
              Text('普通收入 ${moneyText(parsed.incomeAmount)}'),
              Text('退款 ${moneyText(parsed.refundAmount)}'),
              Text('已选择 ${parsed.selectedCount}/${parsed.validCount} 笔'),
            ],
          ),
          if (parsed.summary.isNotEmpty) ...[
            const Divider(height: 24),
            ...parsed.summary.values.map(
              (value) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(value, style: Theme.of(context).textTheme.bodySmall),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _summaryChip(String label, int count, IconData icon) {
    return Chip(
      avatar: Icon(icon, size: 17),
      label: Text('$label $count'),
    );
  }

  Widget _optionsPanel(LedgerStore store, StatementParseResult parsed) {
    final expenseCategories = store.categories
        .where((category) => category.type == EntryType.expense)
        .toList();
    final incomeCategories = store.categories
        .where((category) => category.type == EntryType.income)
        .toList();
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButtonFormField<String>(
            value: store.wallets.any((wallet) => wallet.id == _walletId)
                ? _walletId
                : null,
            decoration: const InputDecoration(
              labelText: '导入到哪个钱包',
              prefixIcon: Icon(QingheIcons.wallet),
            ),
            items: store.wallets
                .map(
                  (wallet) => DropdownMenuItem(
                    value: wallet.id,
                    child: Text(wallet.name),
                  ),
                )
                .toList(),
            onChanged: (value) => setState(() => _walletId = value),
          ),
          const SizedBox(height: 10),
          _dateRangeSelector(parsed),
          const SizedBox(height: 10),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('自动识别分类'),
            subtitle: const Text('根据交易分类、商户与商品说明映射餐饮、购物、交通等分类'),
            value: _autoCategorize,
            onChanged: (value) => setState(() => _autoCategorize = value),
          ),
          if (!_autoCategorize) ...[
            DropdownButtonFormField<String>(
              value: expenseCategories.any((item) => item.id == _defaultExpenseCategoryId)
                  ? _defaultExpenseCategoryId
                  : expenseCategories.firstOrNull?.id,
              decoration: const InputDecoration(labelText: '所有支出默认分类'),
              items: expenseCategories
                  .map((item) => DropdownMenuItem(value: item.id, child: Text(item.name)))
                  .toList(),
              onChanged: (value) => setState(() => _defaultExpenseCategoryId = value),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: incomeCategories.any((item) => item.id == _defaultIncomeCategoryId)
                  ? _defaultIncomeCategoryId
                  : incomeCategories.firstOrNull?.id,
              decoration: const InputDecoration(labelText: '所有收入默认分类'),
              items: incomeCategories
                  .map((item) => DropdownMenuItem(value: item.id, child: Text(item.name)))
                  .toList(),
              onChanged: (value) => setState(() => _defaultIncomeCategoryId = value),
            ),
          ],
          const Divider(height: 24),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('附加平台标签'),
            subtitle: Text('为每笔流水添加“${parsed.source.label}”标签，便于分析页筛选'),
            value: _addPlatformTag,
            onChanged: (value) => setState(() => _addPlatformTag = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('保留平台原始分类为标签'),
            subtitle: const Text('例如“原分类:餐饮美食”，便于与自动分类交叉分析'),
            value: _addOriginalCategoryTag,
            onChanged: (value) => setState(() => _addOriginalCategoryTag = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('保留支付方式为标签'),
            subtitle: const Text('例如“支付方式:余额宝”或“支付方式:零钱”，标签会较多'),
            value: _addPaymentMethodTag,
            onChanged: (value) => setState(() => _addPaymentMethodTag = value),
          ),
          const Text('整批统一标签', style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              ..._tags.map(
                (tag) => InputChip(
                  label: Text(tag),
                  onDeleted: () => setState(() => _tags.remove(tag)),
                ),
              ),
              ActionChip(
                avatar: const Icon(QingheIcons.add, size: 18),
                label: const Text('添加标签'),
                onPressed: _addTag,
              ),
              ...store.allTransactionTags
                  .where((tag) => !_tags.contains(tag))
                  .take(6)
                  .map(
                    (tag) => FilterChip(
                      label: Text(tag),
                      selected: false,
                      onSelected: (_) => setState(() => _tags.add(tag)),
                    ),
                  ),
            ],
          ),
          const Divider(height: 24),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('导入“不计收支 / 中性交易”'),
            subtitle: const Text('仅保留为可查看记录，不进入统计，也不会改变钱包余额'),
            value: _includeNeutral,
            onChanged: (value) => setState(() => _includeNeutral = value),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('同步修改钱包余额'),
            subtitle: const Text('默认关闭。历史流水通常不应再次改变当前钱包余额；只有从完整起始账本重建时才建议开启。'),
            value: _affectsBalance,
            onChanged: (value) => setState(() => _affectsBalance = value),
          ),
          DropdownButtonFormField<DuplicatePolicy>(
            value: _duplicatePolicy,
            decoration: const InputDecoration(
              labelText: '重复流水处理',
              prefixIcon: Icon(QingheIcons.copy),
            ),
            items: const [
              DropdownMenuItem(
                value: DuplicatePolicy.skip,
                child: Text('跳过重复交易（推荐）'),
              ),
              DropdownMenuItem(
                value: DuplicatePolicy.keepAll,
                child: Text('仍然全部导入'),
              ),
            ],
            onChanged: (value) => setState(
              () => _duplicatePolicy = value ?? DuplicatePolicy.skip,
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _noteController,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: '导入批次备注（可选）',
              hintText: '例如：2026 年春夏微信与支付宝对账',
            ),
          ),
        ],
      ),
    );
  }

  Widget _dateRangeSelector(StatementParseResult parsed) {
    final range = _importDateRange;
    final selectedCount = parsed.rows
        .where((row) => row.valid && _matchesDateRange(row))
        .length;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context)
            .colorScheme
            .surfaceContainerHighest
            .withValues(alpha: .46),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('导入时间范围', style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(
            range == null
                ? '全部有效流水'
                : '${_shortDate(range.start)} 至 ${_shortDate(range.end)} · $selectedCount 笔',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pickImportDateRange(parsed),
                  icon: const Icon(QingheIcons.calendar),
                  label: const Text('选择日期范围'),
                ),
              ),
              if (range != null) ...[
                const SizedBox(width: 8),
                IconButton.outlined(
                  tooltip: '清除日期限制',
                  onPressed: () => setState(() {
                    _importDateRange = null;
                    _previewPage = 0;
                  }),
                  icon: const Icon(QingheIcons.close),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _pickImportDateRange(StatementParseResult parsed) async {
    final available = _rangeForRows(parsed.rows);
    if (available == null) {
      _showError('账单中没有可识别的交易日期');
      return;
    }
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(1970),
      lastDate: DateTime.now().add(const Duration(days: 366)),
      initialDateRange: _importDateRange ?? available,
      helpText: '选择要导入的流水日期',
      saveText: '应用范围',
    );
    if (picked == null) return;
    setState(() {
      _importDateRange = picked;
      _previewPage = 0;
    });
  }

  DateTimeRange? _rangeForRows(List<ParsedStatementRow> rows) {
    final dates = rows
        .where((row) => row.valid && row.date != null)
        .map((row) => row.date!)
        .toList();
    if (dates.isEmpty) return null;
    dates.sort();
    final first = dates.first;
    final last = dates.last;
    return DateTimeRange(
      start: DateTime(first.year, first.month, first.day),
      end: DateTime(last.year, last.month, last.day),
    );
  }

  bool _matchesDateRange(ParsedStatementRow row) {
    final range = _importDateRange;
    if (range == null) return true;
    final date = row.date;
    if (date == null) return false;
    final start = DateTime(range.start.year, range.start.month, range.start.day);
    final end = DateTime(
      range.end.year,
      range.end.month,
      range.end.day,
      23,
      59,
      59,
      999,
    );
    return !date.isBefore(start) && !date.isAfter(end);
  }

  List<ParsedStatementRow> _filteredRows(StatementParseResult parsed) {
    return parsed.rows
        .where(_matchesFilter)
        .where((row) => !row.valid || _matchesDateRange(row))
        .toList(growable: false);
  }

  Widget _rowFilters(StatementParseResult parsed) {
    final filters = <String, String>{
      'all': '全部 ${parsed.rows.length}',
      'expense': '支出 ${parsed.expenseCount}',
      'income': '收入 ${parsed.incomeCount}',
      'refund': '退款 ${parsed.refundCount}',
      'neutral': '不计收支 ${parsed.neutralCount}',
      'invalid': '异常 ${parsed.rows.where((row) => !row.valid).length}',
    };
    final visible = _filteredRows(parsed).where((row) => row.valid).toList();
    final selectedVisible = visible.where((row) => row.selected).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: filters.entries
                .map(
                  (entry) => Padding(
                    padding: const EdgeInsets.only(right: 7),
                    child: ChoiceChip(
                      label: Text(entry.value),
                      selected: _rowFilter == entry.key,
                      onSelected: (_) => setState(() {
                        _rowFilter = entry.key;
                        _previewPage = 0;
                      }),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                '当前筛选已选 $selectedVisible/${visible.length} 笔',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            TextButton(
              onPressed: visible.isEmpty
                  ? null
                  : () => setState(() {
                        for (final row in visible) row.selected = true;
                      }),
              child: const Text('全选当前'),
            ),
            TextButton(
              onPressed: visible.isEmpty
                  ? null
                  : () => setState(() {
                        for (final row in visible) row.selected = false;
                      }),
              child: const Text('取消当前'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _rowPreview(LedgerStore store, StatementParseResult parsed) {
    final rows = _filteredRows(parsed);
    if (rows.isEmpty) {
      return const GlassPanel(child: Center(child: Text('当前筛选条件下没有流水')));
    }

    final pageCount = (rows.length / _previewPageSize).ceil();
    final safePage = _previewPage.clamp(0, pageCount - 1).toInt();
    if (safePage != _previewPage) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _previewPage = safePage);
      });
    }
    final start = safePage * _previewPageSize;
    final end = (start + _previewPageSize).clamp(0, rows.length).toInt();
    final pageRows = rows.sublist(start, end);
    final groups = <String, List<ParsedStatementRow>>{};
    for (final row in pageRows) {
      final date = row.date;
      final key = date == null
          ? '时间未知'
          : '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
      groups.putIfAbsent(key, () => <ParsedStatementRow>[]).add(row);
    }

    return GlassPanel(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: '上一页',
                onPressed: safePage <= 0
                    ? null
                    : () => setState(() => _previewPage = safePage - 1),
                icon: const Icon(QingheIcons.chevron_left_rounded),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      '第 ${safePage + 1} / $pageCount 页',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    Text(
                      '本页 ${pageRows.length} 笔 · 共 ${rows.length} 笔',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: '下一页',
                onPressed: safePage >= pageCount - 1
                    ? null
                    : () => setState(() => _previewPage = safePage + 1),
                icon: const Icon(QingheIcons.chevron_right_rounded),
              ),
            ],
          ),
          const Divider(height: 1),
          AnimatedSwitcher(
            duration: LedgerScope.of(context).reducedMotion
                ? Duration.zero
                : const Duration(milliseconds: 220),
            child: Column(
              key: ValueKey('preview-$safePage-${_rowFilter}-${_importDateRange?.start}'),
              children: groups.entries.map((group) {
                return ExpansionTile(
                  key: PageStorageKey('statement-${group.key}-$safePage'),
                  initiallyExpanded: true,
                  maintainState: false,
                  tilePadding: const EdgeInsets.symmetric(horizontal: 8),
                  childrenPadding: EdgeInsets.zero,
                  title: Text(
                    group.key,
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                  subtitle: Text('${group.value.length} 笔流水'),
                  children: [
                    for (var i = 0; i < group.value.length; i++) ...[
                      _statementRow(store, group.value[i]),
                      if (i != group.value.length - 1)
                        const Divider(height: 1, indent: 44),
                    ],
                  ],
                );
              }).toList(growable: false),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statementRow(LedgerStore store, ParsedStatementRow row) {
    final type = row.direction == StatementDirection.expense
        ? EntryType.expense
        : row.direction == StatementDirection.income
            ? EntryType.income
            : EntryType.expense;
    final category = store.categoryById(row.effectiveCategoryId);
    final signed = row.direction == StatementDirection.expense ? -row.amount : row.amount;
    return CheckboxListTile(
      value: row.selected,
      enabled: row.valid,
      onChanged: row.valid
          ? (value) => setState(() => row.selected = value ?? false)
          : null,
      controlAffinity: ListTileControlAffinity.leading,
      title: Row(
        children: [
          Expanded(
            child: Text(
              row.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          MoneyText(
            signed,
            signed: true,
            style: TextStyle(
              fontWeight: FontWeight.w900,
              color: row.direction == StatementDirection.expense
                  ? Theme.of(context).colorScheme.error
                  : Theme.of(context).colorScheme.primary,
            ),
          ),
        ],
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${_dateText(row.date)} · ${row.paymentMethod.isEmpty ? '未知方式' : row.paymentMethod} · ${row.status}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 5),
            Wrap(
              spacing: 6,
              runSpacing: 5,
              children: [
                ActionChip(
                  avatar: Icon(_iconForType(type), size: 16),
                  label: Text(category?.name ?? row.effectiveCategoryId),
                  onPressed: row.valid ? () => _pickRowCategory(store, row, type) : null,
                ),
                ActionChip(
                  avatar: const Icon(QingheIcons.tag, size: 16),
                  label: Text(row.additionalTags.isEmpty
                      ? '单笔标签'
                      : row.additionalTags.join('、')),
                  onPressed: row.valid ? () => _editRowTags(store, row) : null,
                ),
                if (row.isRefund) const Chip(label: Text('退款')),
                if (row.neutral) const Chip(label: Text('不计统计')),
                if (row.excludeFromAnalytics && !row.neutral)
                  const Chip(label: Text('已冲正')),
                if (!row.valid)
                  Chip(
                    avatar: const Icon(QingheIcons.warning, size: 16),
                    label: Text(row.validationMessage ?? '异常'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _batchCard(LedgerStore store, ImportBatch batch) {
    final wallet = store.walletById(batch.walletId);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${_sourceLabel(batch.source)} · ${batch.fileName}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
                IconButton(
                  tooltip: '撤销整批导入',
                  onPressed: () => _undoBatch(store, batch),
                  icon: const Icon(QingheIcons.undo),
                ),
              ],
            ),
            Text(
              '${_dateText(batch.importedAt)} · ${wallet?.name ?? '未知钱包'} · '
              '导入 ${batch.importedCount} 笔 · 跳过 ${batch.skippedCount} 笔',
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(label: Text('支出 ${moneyText(batch.expenseAmount)}')),
                Chip(label: Text('收入 ${moneyText(batch.incomeAmount)}')),
                if (batch.refundAmount > 0)
                  Chip(label: Text('退款 ${moneyText(batch.refundAmount)}')),
                Chip(label: Text(batch.affectsBalance ? '已影响余额' : '未影响余额')),
              ],
            ),
            if (batch.note.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(batch.note),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _pickAndParse() async {
    setState(() => _loading = true);
    try {
      final raw = await _storage.importStatementFile();
      if (raw == null) return;
      final payload = StatementFilePayload.fromPlatformMap(raw);
      final parsed = StatementParser.parse(
        payload,
        expectedSource: _expectedSource,
      );
      setState(() {
        _parsed = parsed;
        _expectedSource = parsed.source;
        _rowFilter = 'all';
        _previewPage = 0;
        _importDateRange = _rangeForRows(parsed.rows);
      });
    } on PlatformException catch (error) {
      _showError(error.message ?? '系统文件读取失败');
    } on FormatException catch (error) {
      _showError(error.message);
    } catch (error) {
      _showError('解析失败：$error');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _confirmImport(
    LedgerStore store,
    StatementParseResult parsed,
  ) async {
    final walletId = _walletId;
    final expenseCategoryId = _defaultExpenseCategoryId;
    final incomeCategoryId = _defaultIncomeCategoryId;
    if (walletId == null || expenseCategoryId == null || incomeCategoryId == null) {
      _showError('请先选择钱包和默认分类');
      return;
    }
    final batchId = newId();
    final options = StatementImportOptions(
      walletId: walletId,
      tags: _tags.toList(growable: false),
      addPlatformTag: _addPlatformTag,
      addOriginalCategoryTag: _addOriginalCategoryTag,
      addPaymentMethodTag: _addPaymentMethodTag,
      autoCategorize: _autoCategorize,
      defaultExpenseCategoryId: expenseCategoryId,
      defaultIncomeCategoryId: incomeCategoryId,
      includeNeutral: _includeNeutral,
      affectsBalance: _affectsBalance,
      duplicatePolicy: _duplicatePolicy,
      batchNote: _noteController.text.trim(),
      startDate: _importDateRange == null
          ? null
          : DateTime(
              _importDateRange!.start.year,
              _importDateRange!.start.month,
              _importDateRange!.start.day,
            ),
      endDate: _importDateRange == null
          ? null
          : DateTime(
              _importDateRange!.end.year,
              _importDateRange!.end.month,
              _importDateRange!.end.day,
              23,
              59,
              59,
              999,
            ),
    );
    final existingKeys = store.entries
        .map(StatementImportService.importKey)
        .toSet();
    final preview = StatementImportService.buildPreview(
      parsed: parsed,
      options: options,
      batchId: batchId,
      existingImportKeys: existingKeys,
    );
    if (preview.entries.isEmpty) {
      _showError('没有可导入的流水。可能全部未勾选、无效或已存在。');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('确认导入？'),
        content: Text(
          '将导入 ${preview.entries.length} 笔流水。\n'
          '重复跳过 ${preview.duplicateCount} 笔，异常跳过 ${preview.invalidCount} 笔，'
          '不计收支跳过 ${preview.excludedNeutralCount} 笔，日期范围外跳过 ${preview.excludedDateCount} 笔。\n\n'
          '${_affectsBalance ? '本次会修改目标钱包余额。' : '本次不会修改当前钱包余额。'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('返回检查'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('确认导入'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _loading = true);
    try {
      final result = await store.importStatementBatch(
        batch: ImportBatch(
          id: batchId,
          source: parsed.source.storageValue,
          fileName: parsed.fileName,
          importedAt: DateTime.now(),
          walletId: walletId,
          importedCount: 0,
          skippedCount: 0,
          duplicateCount: 0,
          expenseAmount: 0,
          incomeAmount: 0,
          refundAmount: 0,
          affectsBalance: _affectsBalance,
          tags: options.tags,
          startDate: options.startDate,
          endDate: options.endDate,
          note: options.batchNote,
        ),
        candidates: preview.entries,
        keepDuplicates: _duplicatePolicy == DuplicatePolicy.keepAll,
        preSkippedCount:
            preview.invalidCount +
            preview.excludedNeutralCount +
            preview.excludedDateCount,
        preDuplicateCount: preview.duplicateCount,
      );
      if (!mounted) return;
      setState(() {
        _parsed = null;
        _importDateRange = null;
        _previewPage = 0;
        _noteController.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '已导入 ${result.importedCount} 笔，跳过重复 ${result.duplicateCount} 笔。'
            '现在可在交易、分析和报告中查看。',
          ),
        ),
      );
    } catch (error) {
      _showError('导入失败：$error');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _addTag() async {
    _tagController.clear();
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('添加统一标签'),
        content: TextField(
          controller: _tagController,
          autofocus: true,
          maxLength: 20,
          decoration: const InputDecoration(hintText: '例如：校园生活、暑期、对账'),
          onSubmitted: (text) => Navigator.pop(dialogContext, text.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, _tagController.text.trim()),
            child: const Text('添加'),
          ),
        ],
      ),
    );
    if (value != null && value.trim().isNotEmpty) {
      setState(() => _tags.add(value.trim()));
    }
  }

  Future<void> _editRowTags(
    LedgerStore store,
    ParsedStatementRow row,
  ) async {
    final controller = TextEditingController();
    final available = store.allTransactionTags
        .where((tag) => !row.additionalTags.contains(tag))
        .take(12)
        .toList();
    final result = await showModalBottomSheet<Set<String>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        final selected = <String>{...row.additionalTags};
        return StatefulBuilder(
          builder: (context, setSheetState) => SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                8,
                16,
                16 + MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('设置这笔流水的标签', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: [
                      ...selected.map((tag) => InputChip(
                            label: Text(tag),
                            onDeleted: () => setSheetState(() => selected.remove(tag)),
                          )),
                      ...available.map((tag) => FilterChip(
                            label: Text(tag),
                            selected: selected.contains(tag),
                            onSelected: (value) => setSheetState(() {
                              if (value) {
                                selected.add(tag);
                              } else {
                                selected.remove(tag);
                              }
                            }),
                          )),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: controller,
                          maxLength: 20,
                          decoration: const InputDecoration(hintText: '输入新的单笔标签'),
                          onSubmitted: (value) {
                            final tag = value.trim();
                            if (tag.isNotEmpty) {
                              setSheetState(() => selected.add(tag));
                              controller.clear();
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        onPressed: () {
                          final tag = controller.text.trim();
                          if (tag.isNotEmpty) {
                            setSheetState(() => selected.add(tag));
                            controller.clear();
                          }
                        },
                        icon: const Icon(QingheIcons.add),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => Navigator.pop(sheetContext, selected),
                      child: const Text('保存单笔标签'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
    controller.dispose();
    if (result != null) {
      setState(() {
        row.additionalTags
          ..clear()
          ..addAll(result);
      });
    }
  }

  Future<void> _pickRowCategory(
    LedgerStore store,
    ParsedStatementRow row,
    EntryType type,
  ) async {
    final categories = store.categories.where((category) => category.type == type).toList();
    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const ListTile(
              title: Text('选择这笔流水的分类', style: TextStyle(fontWeight: FontWeight.w900)),
            ),
            ...categories.map(
              (category) => RadioListTile<String>(
                value: category.id,
                groupValue: row.effectiveCategoryId,
                title: Text(category.name),
                onChanged: (value) => Navigator.pop(sheetContext, value),
              ),
            ),
          ],
        ),
      ),
    );
    if (selected != null) {
      setState(() => row.categoryOverrideId = selected);
    }
  }

  Future<void> _undoBatch(LedgerStore store, ImportBatch batch) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('撤销整批导入？'),
        content: Text(
          '将删除本批次的 ${batch.importedCount} 笔流水。'
          '${batch.affectsBalance ? '钱包余额也会按原方向回滚。' : ''}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('撤销'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await store.undoImportBatch(batch.id);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('该导入批次已撤销')),
      );
    }
  }

  bool _matchesFilter(ParsedStatementRow row) {
    return switch (_rowFilter) {
      'expense' => row.direction == StatementDirection.expense,
      'income' => row.direction == StatementDirection.income && !row.isRefund,
      'refund' => row.isRefund,
      'neutral' => row.neutral,
      'invalid' => !row.valid,
      _ => true,
    };
  }

  IconData _iconForType(EntryType type) =>
      type == EntryType.income ? QingheIcons.income : QingheIcons.expense;

  String _shortDate(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  String _dateText(DateTime? date) {
    if (date == null) return '时间未知';
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')} '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  String _sourceLabel(String source) => switch (source) {
        'wechat' => '微信支付',
        'alipay' => '支付宝',
        _ => source,
      };

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}

extension _FirstOrNull<T> on List<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
