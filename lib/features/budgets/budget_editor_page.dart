import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/qinghe_icons.dart';
import '../../models/entities.dart';
import '../../state/ledger_scope.dart';
import '../../widgets/qinghe_widgets.dart';
import 'budget_calendar_sheet.dart';
import 'budget_templates_page.dart';

import '../../core/qinghe_motion.dart';
class BudgetEditorPage extends StatefulWidget {
  const BudgetEditorPage({
    super.key,
    this.existingBudget,
    required this.initialDate,
  });

  final Budget? existingBudget;
  final DateTime initialDate;

  @override
  State<BudgetEditorPage> createState() => _BudgetEditorPageState();
}

class _BudgetEditorPageState extends State<BudgetEditorPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _totalController;
  final List<_CategoryBudgetDraft> _drafts = [];
  bool _initialized = false;
  bool _categoryMode = true;
  late DateTime _start;
  late DateTime _end;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingBudget;
    final anchor = existing?.start ?? widget.initialDate;
    _start = existing?.start ??
        DateTime(anchor.year, anchor.month, anchor.day);
    _end = existing?.end ??
        DateTime(_start.year, _start.month + 1, _start.day)
            .subtract(const Duration(microseconds: 1));
    _nameController = TextEditingController(text: existing?.name ?? '');
    _totalController = TextEditingController(
      text: existing == null
          ? ''
          : (existing.totalAmount / 100).toStringAsFixed(0),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final store = LedgerScope.read(context);
    final existing = widget.existingBudget;
    final expenseCategories = store.categories
        .where((category) => category.type == EntryType.expense)
        .toList();
    if (existing != null) {
      final items = store.budgetItems
          .where((item) => item.budgetId == existing.id)
          .toList();
      _categoryMode = items.isNotEmpty;
      for (final item in items) {
        final category = item.categoryId == null
            ? null
            : store.categoryById(item.categoryId!);
        _drafts.add(
          _CategoryBudgetDraft(
            category: category ??
                Category(
                  id: item.categoryId ?? item.id,
                  name: item.name,
                  icon: item.icon,
                  type: EntryType.expense,
                ),
            amount: item.amount,
            existingItem: item,
          ),
        );
      }
    } else {
      for (final category in expenseCategories.take(5)) {
        _drafts.add(_CategoryBudgetDraft(category: category));
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _totalController.dispose();
    for (final draft in _drafts) {
      draft.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final categories = store.categories
        .where((category) => category.type == EntryType.expense)
        .toList();

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        title: Text(
          widget.existingBudget == null ? '新建预算' : '编辑预算',
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          if (widget.existingBudget == null)
            TextButton.icon(
              onPressed: () => Navigator.push(
                context,
                QinghePageRoute(builder: (_) => const BudgetTemplatesPage()),
              ),
              icon: const Icon(QingheIcons.info, size: 17),
              label: const Text('模板'),
            ),
          if (widget.existingBudget != null)
            PopupMenuButton<String>(
              onSelected: _handleExistingAction,
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'archive', child: Text('归档预算')),
                PopupMenuItem(value: 'delete', child: Text('删除预算')),
              ],
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
          children: [
            SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: true, label: Text('按分类')),
                ButtonSegment(value: false, label: Text('按总额')),
              ],
              selected: {_categoryMode},
              onSelectionChanged: (value) {
                setState(() => _categoryMode = value.first);
              },
            ),
            const SizedBox(height: 14),
            GlassPanel(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Column(
                children: [
                  _EditorSettingRow(
                    icon: QingheIcons.calendar_today_outlined,
                    label: '周期',
                    value: '自定义周期',
                    onTap: _pickStart,
                  ),
                  const Divider(height: 1),
                  _EditorSettingRow(
                    icon: QingheIcons.calendar,
                    label: '时间范围',
                    value:
                        '${DateFormat('yyyy.M.d').format(_start)} — ${DateFormat('yyyy.M.d').format(_end)}',
                    onTap: _pickStart,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _nameController,
              maxLength: 20,
              decoration: const InputDecoration(
                labelText: '预算名称（可选）',
                hintText: '如：7月日常生活预算',
              ),
            ),
            const SizedBox(height: 6),
            if (_categoryMode)
              GlassPanel(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '设置各分类预算金额',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w900),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => _addCategory(categories),
                          icon: const Icon(QingheIcons.add, size: 16),
                          label: const Text('添加分类'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    for (var index = 0; index < _drafts.length; index++) ...[
                      _CategoryBudgetInputRow(
                        draft: _drafts[index],
                        onRemove: () => _removeDraft(index),
                      ),
                      if (index != _drafts.length - 1)
                        const Divider(height: 1),
                    ],
                    if (_drafts.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        child: Center(
                          child: Text(
                            '请至少添加一个分类',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ),
                      ),
                    const Divider(height: 18),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            '预算合计',
                            style: TextStyle(fontWeight: FontWeight.w900),
                          ),
                        ),
                        Text(
                          moneyText(_draftTotal),
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: scheme.primary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              )
            else
              TextFormField(
                controller: _totalController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: '预算总额',
                  prefixText: '¥ ',
                ),
                validator: (value) => moneyFromYuan(value ?? '') <= 0
                    ? '请输入大于 0 的预算金额'
                    : null,
              ),
            const SizedBox(height: 14),
            Text(
              '快速模板',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _TemplateChip(
                  label: '餐饮',
                  onTap: () => _applyTemplate(categories, '餐饮', 2000),
                ),
                _TemplateChip(
                  label: '通勤',
                  onTap: () => _applyTemplate(categories, '交通', 1000),
                ),
                _TemplateChip(
                  label: '购物',
                  onTap: () => _applyTemplate(categories, '购物', 1200),
                ),
                _TemplateChip(
                  label: '居家',
                  onTap: () => _applyTemplate(categories, '居住', 2400),
                ),
                _TemplateChip(
                  label: '更多模板',
                  onTap: () => Navigator.push(
                    context,
                    QinghePageRoute(
                      builder: (_) => const BudgetTemplatesPage(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('取消'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: _save,
                    child: Text(
                      widget.existingBudget == null ? '保存并创建' : '保存修改',
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  int get _draftTotal => _drafts.fold<int>(
        0,
        (sum, draft) => sum + moneyFromYuan(draft.controller.text),
      );

  Future<void> _pickStart() async {
    final start = await showQingheCalendarPicker(
      context: context,
      initialDate: _start,
      title: '选择开始日期',
    );
    if (start == null || !mounted) return;
    final end = await showQingheCalendarPicker(
      context: context,
      initialDate: _end.isBefore(start) ? start : _end,
      firstDate: start,
      title: '选择结束日期',
    );
    if (end == null || !mounted) return;
    setState(() {
      _start = DateTime(start.year, start.month, start.day);
      _end = DateTime(
        end.year,
        end.month,
        end.day,
        23,
        59,
        59,
        999,
      );
    });
  }

  void _addCategory(List<Category> categories) {
    final available = categories
        .where(
          (category) =>
              !_drafts.any((draft) => draft.category.id == category.id),
        )
        .toList();
    if (available.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('所有支出分类都已添加')),
      );
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (sheetContext) => ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
        children: [
          Text(
            '添加分类',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
          ),
          const SizedBox(height: 12),
          for (final category in available)
            ListTile(
              leading: CircleAvatar(
                child: Icon(iconFromName(category.icon), size: 19),
              ),
              title: Text(category.name),
              trailing: const Icon(QingheIcons.add, size: 18),
              onTap: () {
                setState(() => _drafts.add(_CategoryBudgetDraft(category: category)));
                Navigator.pop(sheetContext);
              },
            ),
        ],
      ),
    );
  }

  void _removeDraft(int index) {
    final draft = _drafts.removeAt(index);
    draft.dispose();
    setState(() {});
  }

  void _applyTemplate(
    List<Category> categories,
    String categoryName,
    int yuan,
  ) {
    if (!_categoryMode) {
      _totalController.text = yuan.toString();
      return;
    }
    final category = categories
        .where((item) => item.name.contains(categoryName))
        .firstOrNull;
    if (category == null) return;
    final existing = _drafts
        .where((draft) => draft.category.id == category.id)
        .firstOrNull;
    if (existing != null) {
      existing.controller.text = yuan.toString();
    } else {
      _drafts.add(_CategoryBudgetDraft(category: category, amount: yuan * 100));
    }
    setState(() {});
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_categoryMode && (_drafts.isEmpty || _draftTotal <= 0)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请至少设置一个有效的分类预算金额')),
      );
      return;
    }
    final store = LedgerScope.read(context);
    final now = DateTime.now();
    final existing = widget.existingBudget;
    final total = _categoryMode
        ? _draftTotal
        : moneyFromYuan(_totalController.text);
    final name = _nameController.text.trim().isEmpty
        ? '${_start.year}年${_start.month}月预算'
        : _nameController.text.trim();
    final budget = Budget(
      id: existing?.id ?? newId(),
      name: name,
      totalAmount: total,
      start: _start,
      end: _end,
      status: existing?.status ?? BudgetStatus.active,
      createdAt: existing?.createdAt ?? now,
      archivedAt: existing?.archivedAt,
    );
    if (existing == null) {
      await store.addBudget(budget);
    } else {
      await store.updateBudget(budget);
    }

    final existingItems = existing == null
        ? const <BudgetItem>[]
        : store.budgetItems
            .where((item) => item.budgetId == existing.id)
            .toList();
    final retainedIds = <String>{};
    if (_categoryMode) {
      for (final draft in _drafts) {
        final amount = moneyFromYuan(draft.controller.text);
        if (amount <= 0) continue;
        final previous = draft.existingItem;
        final item = BudgetItem(
          id: previous?.id ?? newId(),
          budgetId: budget.id,
          name: draft.category.name,
          amount: amount,
          categoryId: draft.category.id,
          icon: previous?.icon ?? draft.category.icon,
          color: previous?.color ?? _budgetColor(draft.category.id),
          calculationType: BudgetCalculationType.manual,
          createdAt: previous?.createdAt ?? now,
        );
        retainedIds.add(item.id);
        if (previous == null) {
          await store.addBudgetItem(item);
        } else {
          await store.updateBudgetItem(item);
        }
      }
    }
    for (final item in existingItems) {
      if (!retainedIds.contains(item.id)) {
        await store.deleteBudgetItem(item.id);
      }
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _handleExistingAction(String action) async {
    final budget = widget.existingBudget;
    if (budget == null) return;
    final store = LedgerScope.read(context);
    if (action == 'archive') {
      await store.archiveBudget(budget.id);
      if (mounted) Navigator.pop(context);
      return;
    }
    if (action == 'delete') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('删除预算？'),
          content: const Text('流水和钱包余额不会被删除，只会解除预算关联。'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('取消'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('删除'),
            ),
          ],
        ),
      );
      if (confirmed == true) {
        await store.deleteBudget(budget.id);
        if (mounted) Navigator.pop(context);
      }
    }
  }

  static int _budgetColor(String categoryId) {
    const palette = [
      0xFFFF6B3D,
      0xFF16966F,
      0xFF3F88D4,
      0xFF8A72DB,
      0xFFE7A840,
      0xFF55A99B,
    ];
    return palette[categoryId.hashCode.abs() % palette.length];
  }
}

class _CategoryBudgetDraft {
  _CategoryBudgetDraft({
    required this.category,
    int amount = 0,
    this.existingItem,
  }) : controller = TextEditingController(
          text: amount <= 0 ? '' : (amount / 100).toStringAsFixed(0),
        );

  final Category category;
  final BudgetItem? existingItem;
  final TextEditingController controller;

  void dispose() => controller.dispose();
}

class _EditorSettingRow extends StatelessWidget {
  const _EditorSettingRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      leading: Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(width: 5),
          const Icon(QingheIcons.next, size: 17),
        ],
      ),
      onTap: onTap,
    );
  }
}

class _CategoryBudgetInputRow extends StatelessWidget {
  const _CategoryBudgetInputRow({
    required this.draft,
    required this.onRemove,
  });

  final _CategoryBudgetDraft draft;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary.withValues(alpha: .1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              iconFromName(draft.category.icon),
              color: Theme.of(context).colorScheme.primary,
              size: 19,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              draft.category.name,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          SizedBox(
            width: 116,
            child: TextField(
              controller: draft.controller,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              textAlign: TextAlign.end,
              decoration: const InputDecoration(
                prefixText: '¥ ',
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 10,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: '移除分类',
            visualDensity: VisualDensity.compact,
            onPressed: onRemove,
            icon: const Icon(QingheIcons.close, size: 17),
          ),
        ],
      ),
    );
  }
}

class _TemplateChip extends StatelessWidget {
  const _TemplateChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      onPressed: onTap,
      label: Text(label),
      side: BorderSide.none,
      backgroundColor:
          Theme.of(context).colorScheme.primary.withValues(alpha: .08),
      labelStyle: TextStyle(
        color: Theme.of(context).colorScheme.primary,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}
