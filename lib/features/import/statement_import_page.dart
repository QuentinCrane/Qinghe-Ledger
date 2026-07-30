import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/qinghe_icons.dart';
import '../../core/qinghe_motion.dart';
import '../../models/entities.dart';
import '../../services/platform_storage.dart';
import '../../state/ledger_scope.dart';
import '../../state/ledger_store.dart';
import '../../widgets/qinghe_widgets.dart';
import '../analytics/analytics_period_picker.dart';
import 'statement_import_service.dart';
import 'statement_models.dart';
import 'statement_parser.dart';

class StatementImportPage extends StatefulWidget {
  const StatementImportPage({
    super.key,
    this.initialSource = StatementSource.auto,
  });

  final StatementSource initialSource;

  @override
  State<StatementImportPage> createState() => _StatementImportPageState();
}

class _StatementImportPageState extends State<StatementImportPage> {
  static const _pageSize = 20;

  final PlatformStorage _storage = PlatformStorage();
  final PageController _wizardController = PageController();
  final TextEditingController _tagController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  StatementSource _expectedSource = StatementSource.auto;
  StatementParseResult? _parsed;
  bool _loading = false;
  int _step = 0;
  int _recordPage = 0;
  String? _walletId;
  DateTime? _rangeStart;
  DateTime? _rangeEnd;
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
  String _amountFilter = 'all';
  int? _amountMinCents;
  int? _amountMaxCents;

  @override
  void initState() {
    super.initState();
    _expectedSource = widget.initialSource;
  }

  @override
  void dispose() {
    _wizardController.dispose();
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
    _defaultIncomeCategoryId ??=
        store.defaultIncomeCategoryId ?? 'other_income';
  }

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: const Text('导入交易流水'),
        actions: [
          if (_parsed != null)
            IconButton(
              tooltip: '重新开始',
              onPressed: _loading ? null : _resetWizard,
              icon: const Icon(QingheIcons.undo),
            ),
        ],
      ),
      body: Column(
        children: [
          _StepHeader(current: _step),
          if (_loading) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: PageView.builder(
              controller: _wizardController,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 4,
              itemBuilder: (context, index) {
                final child = switch (index) {
                  0 => _sourceStep(),
                  1 => _rangeStep(),
                  2 => _optionsStep(store),
                  _ => _recordsStep(store),
                };
                return AnimatedBuilder(
                  animation: _wizardController,
                  child: child,
                  builder: (context, transitionChild) {
                    final currentPage = _wizardController.hasClients
                        ? (_wizardController.page ?? _step.toDouble())
                        : _step.toDouble();
                    final distance = (currentPage - index)
                        .abs()
                        .clamp(0.0, 1.0)
                        .toDouble();
                    return Opacity(
                      opacity: 1 - .22 * distance,
                      child: Transform.scale(
                        scale: 1 - .012 * distance,
                        alignment: Alignment.center,
                        child: transitionChild,
                      ),
                    );
                  },
                );
              },
            ),
          ),
          _bottomActions(store),
        ],
      ),
    );
  }

  Widget _sourceStep() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        const GlassPanel(
          child: CompactSectionTitle(
            title: '下载并选择官方个人账单',
            infoTitle: '为什么必须选择个人对账文件？',
            infoMessage:
                '微信和支付宝的官方个人对账文件包含稳定的表头和交易状态。文件读取后不会立即写入账本，你仍可选择日期、分类、标签，并逐笔确认。',
          ),
        ),
        const SizedBox(height: 14),
        _GuideCard(
          icon: QingheIcons.wechat,
          title: '微信支付',
          format: 'XLSX',
          steps: const [
            '服务',
            '钱包',
            '账单',
            '更多（三个点）',
            '下载账单',
            '用于个人对账',
          ],
        ),
        const SizedBox(height: 12),
        _GuideCard(
          icon: QingheIcons.alipay,
          title: '支付宝',
          format: 'CSV',
          steps: const [
            '我的',
            '账单',
            '更多（三个点）',
            '开具交易流水证明',
            '用于个人对账',
          ],
        ),
        const SizedBox(height: 18),
        GlassPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('文件来源', style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              SegmentedButton<StatementSource>(
                segments: const [
                  ButtonSegment(
                    value: StatementSource.auto,
                    label: Text('自动'),
                    icon: Icon(QingheIcons.sparkle),
                  ),
                  ButtonSegment(
                    value: StatementSource.wechat,
                    label: Text('微信'),
                    icon: Icon(QingheIcons.wechat),
                  ),
                  ButtonSegment(
                    value: StatementSource.alipay,
                    label: Text('支付宝'),
                    icon: Icon(QingheIcons.alipay),
                  ),
                ],
                selected: {_expectedSource},
                onSelectionChanged: (value) {
                  setState(() => _expectedSource = value.first);
                },
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _loading ? null : _pickAndParse,
                  icon: const Icon(QingheIcons.upload),
                  label: Text(_parsed == null ? '选择账单文件' : '重新选择文件'),
                ),
              ),
              if (_parsed != null) ...[
                const SizedBox(height: 12),
                _FileSummary(parsed: _parsed!),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _rangeStep() {
    final parsed = _parsed;
    if (parsed == null)
      return const EmptyState(
        icon: QingheIcons.calendar,
        title: '尚未读取文件',
        message: '请先返回上一步选择微信或支付宝账单。',
      );
    final selected = _rowsInRange(parsed.rows);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        GlassPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const CompactSectionTitle(
                title: '选择导入时间',
                infoTitle: '日期范围',
                infoMessage:
                    '快捷范围以账单文件中最新一笔交易为结束日期；自定义日期可以精确选择开始和结束日。范围外记录不会进入后续预览。',
              ),
              const SizedBox(height: 8),
              Text(
                '当前范围内 ${selected.length} 笔；文件总计 ${parsed.rows.length} 笔。范围外记录不会进入后续预览。',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _DateButton(
                      label: '开始日期',
                      value: _rangeStart,
                      onTap: () => _pickDate(true),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _DateButton(
                      label: '结束日期',
                      value: _rangeEnd,
                      onTap: () => _pickDate(false),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  ActionChip(
                    label: const Text('全部时间'),
                    onPressed: () => _setPresetRange(null),
                  ),
                  ActionChip(
                    label: const Text('最近 1 个月'),
                    onPressed: () => _setPresetRange(30),
                  ),
                  ActionChip(
                    label: const Text('最近 3 个月'),
                    onPressed: () => _setPresetRange(90),
                  ),
                  ActionChip(
                    label: const Text('最近 6 个月'),
                    onPressed: () => _setPresetRange(180),
                  ),
                  ActionChip(
                    label: const Text('本年度'),
                    onPressed: _setCurrentYear,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _RangeSummary(rows: selected),
      ],
    );
  }

  Widget _optionsStep(LedgerStore store) {
    final expenseCategories = store.categories
        .where((item) => item.type == EntryType.expense)
        .toList();
    final incomeCategories = store.categories
        .where((item) => item.type == EntryType.income)
        .toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        GlassPanel(
          child: Column(
            children: [
              QingheSelectField<String>(
                label: '目标钱包',
                value: _walletId,
                leading: QingheIcons.wallet,
                options: store.wallets
                    .map(
                      (wallet) => QingheSelectOption(
                        value: wallet.id,
                        label: wallet.name,
                        icon: iconFromName(wallet.icon),
                        subtitle: '当前余额 ${moneyText(wallet.balance)}',
                      ),
                    )
                    .toList(growable: false),
                onChanged: (value) => setState(() => _walletId = value),
              ),
              const SizedBox(height: 12),
              QingheSelectField<String>(
                label: '默认支出分类',
                value: _defaultExpenseCategoryId,
                leading: QingheIcons.category,
                options: expenseCategories
                    .map(
                      (category) => QingheSelectOption(
                        value: category.id,
                        label: category.name,
                        icon: iconFromName(category.icon),
                      ),
                    )
                    .toList(growable: false),
                onChanged: (value) =>
                    setState(() => _defaultExpenseCategoryId = value),
              ),
              const SizedBox(height: 12),
              QingheSelectField<String>(
                label: '默认收入分类',
                value: _defaultIncomeCategoryId,
                leading: QingheIcons.income,
                options: incomeCategories
                    .map(
                      (category) => QingheSelectOption(
                        value: category.id,
                        label: category.name,
                        icon: iconFromName(category.icon),
                      ),
                    )
                    .toList(growable: false),
                onChanged: (value) =>
                    setState(() => _defaultIncomeCategoryId = value),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        GlassPanel(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              SwitchListTile(
                title: const Text('自动匹配分类'),
                subtitle: const Text('根据交易类型、商户和原分类推测分类'),
                value: _autoCategorize,
                onChanged: (value) => setState(() => _autoCategorize = value),
              ),
              SwitchListTile(
                title: const Text('附加平台标签'),
                subtitle: const Text('自动添加“微信支付”或“支付宝”'),
                value: _addPlatformTag,
                onChanged: (value) => setState(() => _addPlatformTag = value),
              ),
              SwitchListTile(
                title: const Text('保留原分类标签'),
                value: _addOriginalCategoryTag,
                onChanged: (value) =>
                    setState(() => _addOriginalCategoryTag = value),
              ),
              SwitchListTile(
                title: const Text('保留支付方式标签'),
                value: _addPaymentMethodTag,
                onChanged: (value) =>
                    setState(() => _addPaymentMethodTag = value),
              ),
              SwitchListTile(
                title: const Text('包含“不计收支”记录'),
                subtitle: const Text('默认跳过转账、充值等中性记录'),
                value: _includeNeutral,
                onChanged: (value) => setState(() => _includeNeutral = value),
              ),
              SwitchListTile(
                title: const Text('同步修改钱包余额'),
                subtitle: const Text('导入历史账单建议关闭，避免重复影响当前余额'),
                value: _affectsBalance,
                onChanged: (value) => setState(() => _affectsBalance = value),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        GlassPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('整批统一标签',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  ..._tags.map((tag) => InputChip(
                        label: Text(tag),
                        onDeleted: () => setState(() => _tags.remove(tag)),
                      )),
                  ActionChip(
                    avatar: const Icon(QingheIcons.add, size: 16),
                    label: const Text('添加'),
                    onPressed: _addTag,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _noteController,
                maxLines: 2,
                decoration: const InputDecoration(labelText: '批次备注（可选）'),
              ),
              const SizedBox(height: 12),
              SegmentedButton<DuplicatePolicy>(
                segments: const [
                  ButtonSegment(
                    value: DuplicatePolicy.skip,
                    label: Text('跳过重复'),
                  ),
                  ButtonSegment(
                    value: DuplicatePolicy.keepAll,
                    label: Text('保留全部'),
                  ),
                ],
                selected: {_duplicatePolicy},
                onSelectionChanged: (value) {
                  setState(() => _duplicatePolicy = value.first);
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _recordsStep(LedgerStore store) {
    final parsed = _parsed;
    if (parsed == null) return const SizedBox.shrink();
    final rows = _visibleRows(parsed.rows);
    final pageCount = max(1, (rows.length / _pageSize).ceil());
    final page = _recordPage.clamp(0, pageCount - 1).toInt();
    final start = page * _pageSize;
    final pageRows = rows.skip(start).take(_pageSize).toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
          child: Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'all', label: Text('全部')),
                    ButtonSegment(value: 'expense', label: Text('支出')),
                    ButtonSegment(value: 'income', label: Text('收入')),
                    ButtonSegment(value: 'refund', label: Text('退款')),
                    ButtonSegment(value: 'neutral', label: Text('中性')),
                  ],
                  selected: {_rowFilter},
                  onSelectionChanged: (value) {
                    setState(() {
                      _rowFilter = value.first;
                      _recordPage = 0;
                    });
                  },
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '金额筛选',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
              const SizedBox(height: 5),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: 'all', label: Text('不限')),
                    ButtonSegment(value: 'under50', label: Text('≤50')),
                    ButtonSegment(value: '50to200', label: Text('50–200')),
                    ButtonSegment(value: '200to500', label: Text('200–500')),
                    ButtonSegment(value: 'over500', label: Text('≥500')),
                    ButtonSegment(value: 'custom', label: Text('自定义')),
                  ],
                  selected: {_amountFilter},
                  onSelectionChanged: (value) {
                    final next = value.first;
                    if (next == 'custom') {
                      _pickAmountRange();
                      return;
                    }
                    setState(() {
                      _amountFilter = next;
                      _amountMinCents = null;
                      _amountMaxCents = null;
                      _recordPage = 0;
                    });
                  },
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '第 ${page + 1}/$pageCount 页 · 共 ${rows.length} 笔',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  TextButton(
                    onPressed: () => _selectVisible(rows, true),
                    child: const Text('全选'),
                  ),
                  TextButton(
                    onPressed: () => _selectVisible(rows, false),
                    child: const Text('取消'),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: pageRows.isEmpty
              ? const EmptyState(
                  icon: QingheIcons.filter,
                  title: '当前筛选没有记录',
                  message: '请调整时间范围或记录类型。',
                )
              : ListView.separated(
                  key: PageStorageKey('import-record-page-$page-$_rowFilter'),
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                  itemCount: pageRows.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 7),
                  itemBuilder: (context, index) {
                    final row = pageRows[index];
                    return _ImportRowTile(
                      row: row,
                      onChanged: (value) =>
                          setState(() => row.selected = value),
                      onCategory:
                          row.valid ? () => _pickRowCategory(store, row) : null,
                      onTags: () => _editRowTags(row),
                    );
                  },
                ),
        ),
        if (pageCount > 1)
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: page == 0
                          ? null
                          : () => setState(() => _recordPage = page - 1),
                      icon: const Icon(QingheIcons.back),
                      label: const Text('上一页'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: page >= pageCount - 1
                          ? null
                          : () => setState(() => _recordPage = page + 1),
                      icon: const Icon(QingheIcons.next),
                      label: const Text('下一页'),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _bottomActions(LedgerStore store) {
    final canNext = switch (_step) {
      0 => _parsed != null,
      1 => _rowsInRange(_parsed?.rows ?? const []).isNotEmpty,
      2 => _walletId != null &&
          _defaultExpenseCategoryId != null &&
          _defaultIncomeCategoryId != null,
      _ => true,
    };
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          border: Border(
            top: BorderSide(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
        ),
        child: Row(
          children: [
            if (_step > 0)
              Expanded(
                child: OutlinedButton(
                  onPressed: _loading ? null : () => _goTo(_step - 1),
                  child: const Text('上一步'),
                ),
              ),
            if (_step > 0) const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: FilledButton(
                onPressed: _loading || !canNext
                    ? null
                    : _step == 3
                        ? () => _confirmImport(store)
                        : () => _goTo(_step + 1),
                child: AnimatedSwitcher(
                  duration: QingheMotion.resolve(
                    context,
                    QingheMotion.small,
                  ),
                  child: Text(
                    _step == 3 ? '确认导入' : '下一步',
                    key: ValueKey(_step == 3),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<ParsedStatementRow> _rowsInRange(List<ParsedStatementRow> rows) {
    return rows.where((row) {
      final date = row.date;
      if (date == null) return true;
      if (_rangeStart != null && date.isBefore(_startOfDay(_rangeStart!))) {
        return false;
      }
      if (_rangeEnd != null && date.isAfter(_endOfDay(_rangeEnd!))) {
        return false;
      }
      return true;
    }).toList();
  }

  List<ParsedStatementRow> _visibleRows(List<ParsedStatementRow> rows) {
    return _rowsInRange(rows).where((row) {
      final matchesType = switch (_rowFilter) {
        'expense' => row.direction == StatementDirection.expense,
        'income' => row.direction == StatementDirection.income && !row.isRefund,
        'refund' => row.isRefund,
        'neutral' => row.neutral,
        _ => true,
      };
      if (!matchesType) return false;
      return switch (_amountFilter) {
        'under50' => row.amount < 5000,
        '50to200' => row.amount >= 5000 && row.amount < 20000,
        '200to500' => row.amount >= 20000 && row.amount < 50000,
        'over500' => row.amount >= 50000,
        'custom' =>
          (_amountMinCents == null || row.amount >= _amountMinCents!) &&
              (_amountMaxCents == null || row.amount <= _amountMaxCents!),
        _ => true,
      };
    }).toList();
  }

  Future<void> _pickAmountRange() async {
    final minController = TextEditingController(
      text: _amountMinCents == null
          ? ''
          : (_amountMinCents! / 100).toStringAsFixed(2),
    );
    final maxController = TextEditingController(
      text: _amountMaxCents == null
          ? ''
          : (_amountMaxCents! / 100).toStringAsFixed(2),
    );
    final result = await showDialog<(int?, int?)>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('自定义金额范围'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: minController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration:
                  const InputDecoration(labelText: '最低金额（元）', hintText: '不限'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: maxController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration:
                  const InputDecoration(labelText: '最高金额（元）', hintText: '不限'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () {
              final min = _parseAmountInput(minController.text);
              final max = _parseAmountInput(maxController.text);
              if (min != null && max != null && min > max) return;
              Navigator.pop(dialogContext, (min, max));
            },
            child: const Text('应用'),
          ),
        ],
      ),
    );
    minController.dispose();
    maxController.dispose();
    if (result == null || !mounted) return;
    final (min, max) = result;
    setState(() {
      if (min == null && max == null) {
        _amountFilter = 'all';
        _amountMinCents = null;
        _amountMaxCents = null;
      } else {
        _amountFilter = 'custom';
        _amountMinCents = min;
        _amountMaxCents = max;
      }
      _recordPage = 0;
    });
  }

  static int? _parseAmountInput(String value) {
    final normalized = value.trim().replaceAll(',', '');
    if (normalized.isEmpty) return null;
    final amount = double.tryParse(normalized);
    if (amount == null || amount < 0) return null;
    return (amount * 100).round();
  }

  void _selectVisible(List<ParsedStatementRow> rows, bool value) {
    setState(() {
      for (final row in rows) {
        if (row.valid && !row.excludeFromImport) row.selected = value;
      }
    });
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
      final dates = parsed.rows
          .map((row) => row.date)
          .whereType<DateTime>()
          .toList()
        ..sort();
      setState(() {
        _parsed = parsed;
        _expectedSource = parsed.source;
        _rangeStart = dates.isEmpty ? null : dates.first;
        _rangeEnd = dates.isEmpty ? null : dates.last;
        _recordPage = 0;
        _amountFilter = 'all';
        _amountMinCents = null;
        _amountMaxCents = null;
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

  Future<void> _confirmImport(LedgerStore store) async {
    final parsed = _parsed;
    final walletId = _walletId;
    final expenseCategoryId = _defaultExpenseCategoryId;
    final incomeCategoryId = _defaultIncomeCategoryId;
    if (parsed == null ||
        walletId == null ||
        expenseCategoryId == null ||
        incomeCategoryId == null) {
      _showError('请完成文件、钱包和默认分类选择');
      return;
    }

    final allowed = _rowsInRange(parsed.rows).toSet();
    final originalSelection = <ParsedStatementRow, bool>{
      for (final row in parsed.rows) row: row.selected,
    };
    for (final row in parsed.rows) {
      if (!allowed.contains(row)) row.selected = false;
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
    );
    final preview = StatementImportService.buildPreview(
      parsed: parsed,
      options: options,
      batchId: batchId,
      existingImportKeys:
          store.entries.map(StatementImportService.importKey).toSet(),
    );
    for (final item in originalSelection.entries) {
      item.key.selected = item.value;
    }
    if (preview.entries.isEmpty) {
      _showError('没有可导入的流水。请检查时间范围、勾选状态或重复规则。');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('确认导入'),
        content: Text(
          '将导入 ${preview.entries.length} 笔流水。\n'
          '重复 ${preview.duplicateCount} 笔，异常 ${preview.invalidCount} 笔，'
          '中性跳过 ${preview.excludedNeutralCount} 笔。\n\n'
          '${_affectsBalance ? '会同步修改钱包余额。' : '不会修改当前钱包余额。'}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('返回'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('开始导入'),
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
          startDate: _rangeStart,
          endDate: _rangeEnd,
          note: options.batchNote,
        ),
        candidates: preview.entries,
        keepDuplicates: _duplicatePolicy == DuplicatePolicy.keepAll,
        preSkippedCount: preview.invalidCount + preview.excludedNeutralCount,
        preDuplicateCount: preview.duplicateCount,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '已导入 ${result.importedCount} 笔，跳过重复 ${result.duplicateCount} 笔。',
          ),
        ),
      );
      Navigator.pop(context);
    } catch (error) {
      _showError('导入失败：$error');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickDate(bool start) async {
    final initial = start ? _rangeStart : _rangeEnd;
    final value = await showQingheDatePicker(
      context: context,
      initialDate: initial ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      title: start ? '选择开始日期' : '选择结束日期',
    );
    if (value == null) return;
    setState(() {
      if (start) {
        _rangeStart = value;
        if (_rangeEnd != null && _rangeEnd!.isBefore(value)) _rangeEnd = value;
      } else {
        _rangeEnd = value;
        if (_rangeStart != null && _rangeStart!.isAfter(value)) {
          _rangeStart = value;
        }
      }
      _recordPage = 0;
    });
  }

  void _setPresetRange(int? days) {
    final parsed = _parsed;
    if (parsed == null) return;
    final dates = parsed.rows
        .map((row) => row.date)
        .whereType<DateTime>()
        .toList()
      ..sort();
    if (dates.isEmpty) return;
    setState(() {
      _rangeEnd = dates.last;
      _rangeStart = days == null
          ? dates.first
          : dates.last.subtract(Duration(days: days - 1));
      _recordPage = 0;
    });
  }

  void _setCurrentYear() {
    final year = DateTime.now().year;
    setState(() {
      _rangeStart = DateTime(year);
      _rangeEnd = DateTime(year, 12, 31);
      _recordPage = 0;
    });
  }

  Future<void> _addTag() async {
    _tagController.clear();
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('添加整批标签'),
        content: TextField(
          controller: _tagController,
          autofocus: true,
          maxLength: 20,
          decoration: const InputDecoration(hintText: '例如：校园、暑期、个人对账'),
          onSubmitted: (value) => Navigator.pop(dialogContext, value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, _tagController.text.trim()),
            child: const Text('添加'),
          ),
        ],
      ),
    );
    if (value != null && value.isNotEmpty) setState(() => _tags.add(value));
  }

  Future<void> _editRowTags(ParsedStatementRow row) async {
    final controller = TextEditingController(
      text: row.additionalTags.join('、'),
    );
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('单笔标签'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: '多个标签使用逗号或顿号分隔'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: const Text('保存'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result == null) return;
    setState(() {
      row.additionalTags
        ..clear()
        ..addAll(
          result
              .split(RegExp(r'[,，、]'))
              .map((item) => item.trim())
              .where((item) => item.isNotEmpty),
        );
    });
  }

  Future<void> _pickRowCategory(
    LedgerStore store,
    ParsedStatementRow row,
  ) async {
    final type = row.direction == StatementDirection.income
        ? EntryType.income
        : EntryType.expense;
    final categories =
        store.categories.where((item) => item.type == type).toList();
    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const ListTile(title: Text('选择分类')),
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
    if (selected != null) setState(() => row.categoryOverrideId = selected);
  }

  void _goTo(int step) {
    final store = LedgerScope.read(context);
    final next = step.clamp(0, 3).toInt();
    setState(() => _step = next);
    _wizardController.animateToPage(
      next,
      duration: QingheMotion.resolve(
        context,
        QingheMotion.page,
        appReducedMotion: store.reducedMotion,
      ),
      curve: QingheMotion.emphasized,
    );
  }

  void _resetWizard() {
    setState(() {
      _parsed = null;
      _step = 0;
      _recordPage = 0;
      _rangeStart = null;
      _rangeEnd = null;
      _amountFilter = 'all';
      _amountMinCents = null;
      _amountMaxCents = null;
    });
    _wizardController.jumpToPage(0);
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  static DateTime _startOfDay(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  static DateTime _endOfDay(DateTime value) =>
      DateTime(value.year, value.month, value.day, 23, 59, 59, 999, 999);
}

class _StepHeader extends StatelessWidget {
  const _StepHeader({required this.current});

  final int current;

  @override
  Widget build(BuildContext context) {
    const labels = ['选择文件', '选择范围', '导入选项', '预览确认'];
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(labels.length, (index) {
          final completed = index < current;
          final active = index == current;
          final color = completed || active ? scheme.primary : scheme.outlineVariant;
          return Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    children: [
                      AnimatedContainer(
                        duration: QingheMotion.resolve(
                          context,
                          QingheMotion.small,
                        ),
                        curve: QingheMotion.emphasized,
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: completed
                              ? scheme.primary.withValues(alpha: .10)
                              : active
                                  ? scheme.primary
                                  : scheme.surfaceContainerHighest,
                          shape: BoxShape.circle,
                          border: Border.all(color: color),
                        ),
                        alignment: Alignment.center,
                        child: AnimatedSwitcher(
                          duration: QingheMotion.resolve(
                            context,
                            QingheMotion.small,
                          ),
                          child: completed
                              ? Icon(
                                  QingheIcons.check,
                                  key: ValueKey('done-$index'),
                                  size: 16,
                                  color: scheme.primary,
                                )
                              : Text(
                                  '${index + 1}',
                                  key: ValueKey('number-$index-$active'),
                                  style: TextStyle(
                                    color: active
                                        ? scheme.onPrimary
                                        : scheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        labels[index],
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: active || completed
                                  ? scheme.primary
                                  : scheme.onSurfaceVariant,
                              fontWeight: active
                                  ? FontWeight.w900
                                  : FontWeight.w600,
                              fontSize: 10,
                            ),
                      ),
                    ],
                  ),
                ),
                if (index != labels.length - 1)
                  Expanded(
                    child: AnimatedContainer(
                      duration: QingheMotion.resolve(
                        context,
                        QingheMotion.small,
                      ),
                      curve: QingheMotion.emphasized,
                      height: 1.5,
                      margin: const EdgeInsets.only(top: 13),
                      color: index < current
                          ? scheme.primary.withValues(alpha: .65)
                          : scheme.outlineVariant,
                    ),
                  ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

class _GuideCard extends StatelessWidget {
  const _GuideCard({
    required this.icon,
    required this.title,
    required this.format,
    required this.steps,
  });

  final IconData icon;
  final String title;
  final String format;
  final List<String> steps;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: AnimatedMetricIcon(icon: icon, size: 21),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                    Text(
                      '官方个人对账文件 · $format',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '${steps.length} 步',
                  style: const TextStyle(
                      fontSize: 11, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...List.generate(steps.length, (index) {
            final last = index == steps.length - 1;
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 28,
                    child: Column(
                      children: [
                        Container(
                          width: 23,
                          height: 23,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: index == steps.length - 1
                                ? scheme.primary
                                : scheme.surfaceContainerHigh,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '${index + 1}',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                              color: index == steps.length - 1
                                  ? scheme.onPrimary
                                  : scheme.onSurface,
                            ),
                          ),
                        ),
                        if (!last)
                          Expanded(
                            child: Container(
                              width: 1.5,
                              color: scheme.outlineVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: last ? 0 : 11),
                      child: Text(
                        steps[index],
                        style: TextStyle(
                          fontWeight: last ? FontWeight.w900 : FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _FileSummary extends StatelessWidget {
  const _FileSummary({required this.parsed});

  final StatementParseResult parsed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context)
            .colorScheme
            .primaryContainer
            .withValues(alpha: .5),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const AnimatedMetricIcon(icon: QingheIcons.verified),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '${parsed.source.label} · ${parsed.fileName}\n'
              '${parsed.validCount} 笔有效，退款 ${parsed.refundCount} 笔',
            ),
          ),
        ],
      ),
    );
  }
}

class _DateButton extends StatelessWidget {
  const _DateButton(
      {required this.label, required this.value, required this.onTap});

  final String label;
  final DateTime? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dateText = value == null
        ? '不限'
        : '${value!.year}-${value!.month.toString().padLeft(2, '0')}-'
            '${value!.day.toString().padLeft(2, '0')}';
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      child: Row(
        children: [
          const Icon(QingheIcons.calendar, size: 17),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
                const SizedBox(height: 1),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    dateText,
                    maxLines: 1,
                    style: Theme.of(context)
                        .textTheme
                        .labelLarge
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RangeSummary extends StatelessWidget {
  const _RangeSummary({required this.rows});

  final List<ParsedStatementRow> rows;

  @override
  Widget build(BuildContext context) {
    final valid = rows.where((row) => row.valid).toList();
    final expense = valid
        .where((row) => row.direction == StatementDirection.expense)
        .fold<int>(0, (sum, row) => sum + row.amount);
    final income = valid
        .where((row) =>
            row.direction == StatementDirection.income && !row.isRefund)
        .fold<int>(0, (sum, row) => sum + row.amount);
    final neutral = valid
        .where((row) =>
            row.direction == StatementDirection.neutral && !row.isRefund)
        .length;
    final refundsWithoutOrderId = valid
        .where((row) =>
            row.isRefund &&
            row.externalId.trim().isEmpty &&
            row.merchantOrderId.trim().isEmpty)
        .length;
    final warnings = <String>[
      if (neutral > 0) '有 $neutral 笔记录被识别为“不计收支”，请确认它们是否为转账、失败交易或未识别格式。',
      if (refundsWithoutOrderId > 0)
        '有 $refundsWithoutOrderId 笔退款缺少订单号，导入后无法稳定关联原消费。',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (warnings.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.tertiaryContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.warning_amber_rounded,
                    size: 19,
                    color: Theme.of(context).colorScheme.onTertiaryContainer),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    warnings.join('\n'),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onTertiaryContainer,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.42,
          children: [
            _ImportStatCard(
              label: '范围内记录',
              value: '${valid.length} 笔',
              icon: QingheIcons.transactions,
            ),
            _ImportStatCard(
              label: '退款',
              value: '${valid.where((row) => row.isRefund).length} 笔',
              icon: QingheIcons.undo,
            ),
            _ImportStatCard(
              label: '支出原额',
              value: moneyText(expense),
              icon: QingheIcons.expense,
            ),
            _ImportStatCard(
              label: '普通收入',
              value: moneyText(income),
              icon: QingheIcons.income,
            ),
          ],
        ),
      ],
    );
  }
}

class _ImportStatCard extends StatelessWidget {
  const _ImportStatCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GlassPanel(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 18, color: scheme.onPrimaryContainer),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ImportRowTile extends StatelessWidget {
  const _ImportRowTile({
    required this.row,
    required this.onChanged,
    this.onCategory,
    required this.onTags,
  });

  final ParsedStatementRow row;
  final ValueChanged<bool> onChanged;
  final VoidCallback? onCategory;
  final VoidCallback onTags;

  @override
  Widget build(BuildContext context) {
    final color = row.direction == StatementDirection.income
        ? const Color(0xFF287CC2)
        : const Color(0xFFD95F59);
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(16),
      child: CheckboxListTile(
        value: row.selected && row.valid && !row.excludeFromImport,
        onChanged: row.valid && !row.excludeFromImport
            ? (value) => onChanged(value ?? false)
            : null,
        controlAffinity: ListTileControlAffinity.leading,
        secondary: IconButton(
          tooltip: '标签',
          onPressed: onTags,
          icon: const Icon(QingheIcons.tag),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                row.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            Text(
              '${row.direction == StatementDirection.income ? '+' : '-'}${moneyText(row.amount)}',
              style: TextStyle(color: color, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        subtitle: InkWell(
          onTap: onCategory,
          child: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              '${_date(row.date)} · ${row.originalCategory.isEmpty ? '未分类' : row.originalCategory}'
              '${row.excludeFromImport ? ' · 交易关闭订单对应退款，默认跳过' : row.validationMessage == null ? '' : ' · ${row.validationMessage}'}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ),
    );
  }

  static String _date(DateTime? value) {
    if (value == null) return '时间无效';
    return '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
  }
}
