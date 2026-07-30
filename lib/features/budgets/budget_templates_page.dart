import 'dart:math';

import 'package:flutter/material.dart';
import '../../core/accounting_period.dart';
import '../../core/qinghe_icons.dart';

import '../../models/entities.dart';
import '../../state/ledger_scope.dart';
import '../../widgets/qinghe_widgets.dart';
import 'budget_calendar_sheet.dart';

import '../../core/qinghe_motion.dart';
class BudgetTemplatesPage extends StatelessWidget {
  const BudgetTemplatesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final templates = [...store.budgetTemplates]
      ..sort((left, right) => right.createdAt.compareTo(left.createdAt));
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: const Text(
          '预算模板',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            tooltip: '新建模板',
            onPressed: () => Navigator.push(
              context,
              QinghePageRoute(
                builder: (_) => const BudgetTemplateEditorPage(),
              ),
            ),
            icon: const Icon(QingheIcons.add),
          ),
        ],
      ),
      body: templates.isEmpty
          ? EmptyState(
              icon: QingheIcons.copy_all_outlined,
              title: '还没有预算模板',
              message: '把常用预算结构保存下来，下个月可以一键复用。',
              action: '新建模板',
              onAction: () => Navigator.push(
                context,
                QinghePageRoute(
                  builder: (_) => const BudgetTemplateEditorPage(),
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
              itemCount: templates.length,
              itemBuilder: (context, index) {
                final template = templates[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _TemplateCard(template: template),
                );
              },
            ),
    );
  }
}

class _TemplateCard extends StatelessWidget {
  const _TemplateCard({required this.template});

  final BudgetTemplate template;

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final itemTotal = template.items.fold<int>(
      0,
      (sum, item) => sum + item.amount,
    );
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor:
                    Theme.of(context).colorScheme.primaryContainer,
                child: const Icon(QingheIcons.dashboard_customize_outlined),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      template.name,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w900),
                    ),
                    Text(
                      '${template.items.length} 个小项 · '
                      '已分配 ${moneyText(itemTotal)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (value) async {
                  switch (value) {
                    case 'edit':
                      await Navigator.push(
                        context,
                        QinghePageRoute(
                          builder: (_) => BudgetTemplateEditorPage(
                            existing: template,
                          ),
                        ),
                      );
                      break;
                    case 'delete':
                      await store.deleteBudgetTemplate(template.id);
                      break;
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('编辑模板')),
                  PopupMenuItem(value: 'delete', child: Text('删除模板')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '模板总额',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 2),
                    MoneyText(template.totalAmount, size: 26),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: () => _useTemplate(context, template),
                icon: const Icon(QingheIcons.playlist_add_check_rounded),
                label: const Text('创建预算'),
              ),
            ],
          ),
          if (template.items.isNotEmpty) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: template.items
                  .take(8)
                  .map(
                    (item) => Chip(
                      avatar: Icon(
                        iconFromName(item.icon),
                        size: 17,
                        color: Color(item.color),
                      ),
                      label: Text('${item.name} ${moneyText(item.amount)}'),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _useTemplate(
    BuildContext context,
    BudgetTemplate template,
  ) async {
    final store = LedgerScope.read(context);
    final now = DateTime.now();
    final period = AccountingPeriodBounds.resolve(
      date: now,
      unit: AccountingPeriodUnit.month,
      useCustomCalendar: store.useCustomAccountingCalendar,
      cycleStartDay: store.accountingCycleStartDay,
      fiscalYearStartMonth: store.fiscalYearStartMonth,
    );
    final nameController = TextEditingController(
      text: '${period.label}${template.name}',
    );
    var start = period.start;
    var end = period.end;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('从模板创建预算'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: '预算名称'),
                ),
                const SizedBox(height: 12),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('开始日期'),
                  subtitle: Text(_date(start)),
                  onTap: () async {
                    final selected = await showQingheCalendarPicker(
                      context: dialogContext,
                      initialDate: start,
                      title: '选择开始日期',
                    );
                    if (selected != null) {
                      setDialogState(() => start = selected);
                    }
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('结束日期'),
                  subtitle: Text(_date(end)),
                  onTap: () async {
                    final selected = await showQingheCalendarPicker(
                      context: dialogContext,
                      initialDate: end,
                      firstDate: start,
                      title: '选择结束日期',
                    );
                    if (selected != null) {
                      setDialogState(
                        () => end = DateTime(
                          selected.year,
                          selected.month,
                          selected.day,
                          23,
                          59,
                          59,
                          999,
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('创建'),
            ),
          ],
        ),
      ),
    );
    final name = nameController.text;
    nameController.dispose();
    if (confirmed != true || !context.mounted) return;
    await store.createBudgetFromTemplate(
      template: template,
      name: name,
      start: start,
      end: end,
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('已从“${template.name}”创建预算')),
      );
    }
  }

  static String _date(DateTime value) =>
      '${value.year}-${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
}

class BudgetTemplateEditorPage extends StatefulWidget {
  const BudgetTemplateEditorPage({super.key, this.existing});

  final BudgetTemplate? existing;

  @override
  State<BudgetTemplateEditorPage> createState() =>
      _BudgetTemplateEditorPageState();
}

class _BudgetTemplateEditorPageState
    extends State<BudgetTemplateEditorPage> {
  late final TextEditingController nameController;
  late final TextEditingController totalController;
  late final List<_TemplateItemDraft> drafts;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    nameController = TextEditingController(text: existing?.name ?? '基础生活预算');
    totalController = TextEditingController(
      text: existing == null
          ? '3000'
          : (existing.totalAmount / 100).toStringAsFixed(2),
    );
    drafts = existing?.items
            .map((item) => _TemplateItemDraft.fromItem(item))
            .toList() ??
        <_TemplateItemDraft>[];
  }

  @override
  void dispose() {
    nameController.dispose();
    totalController.dispose();
    for (final draft in drafts) {
      draft.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final expenseCategories = store.categories
        .where((category) => category.type == EntryType.expense)
        .toList();
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: Text(widget.existing == null ? '新建预算模板' : '编辑预算模板'),
        actions: [
          TextButton(onPressed: _save, child: const Text('保存')),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          GlassPanel(
            child: Column(
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: '模板名称'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: totalController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: '模板总额',
                    prefixText: '¥ ',
                  ),
                ),
              ],
            ),
          ),
          SectionHeader(
            '预算小项',
            action: '新增',
            onAction: () => setState(
              () => drafts.add(_TemplateItemDraft.empty()),
            ),
          ),
          if (drafts.isEmpty)
            const GlassPanel(
              child: Text('可以只保存总额，也可以加入餐饮、交通等常用小项。'),
            )
          else
            ...List.generate(drafts.length, (index) {
              final draft = drafts[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: GlassPanel(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '小项 ${index + 1}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: '删除小项',
                            onPressed: () {
                              setState(() {
                                drafts.removeAt(index).dispose();
                              });
                            },
                            icon: const Icon(QingheIcons.delete_outline),
                          ),
                        ],
                      ),
                      TextField(
                        controller: draft.name,
                        decoration: const InputDecoration(labelText: '名称'),
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<BudgetCalculationType>(
                borderRadius: BorderRadius.circular(18),
                        initialValue: draft.calculationType,
                        decoration: const InputDecoration(labelText: '额度计算方式'),
                        items: const [
                          DropdownMenuItem(
                            value: BudgetCalculationType.manual,
                            child: Text('手动填写'),
                          ),
                          DropdownMenuItem(
                            value: BudgetCalculationType.formula,
                            child: Text('公式：天数 × 每日额度'),
                          ),
                          DropdownMenuItem(
                            value: BudgetCalculationType.calendar,
                            child: Text('日历逐日分配'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => draft.calculationType = value);
                          }
                        },
                      ),
                      const SizedBox(height: 10),
                      if (draft.calculationType ==
                          BudgetCalculationType.manual)
                        TextField(
                          controller: draft.amount,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: '金额',
                            prefixText: '¥ ',
                          ),
                        ),
                      if (draft.calculationType ==
                          BudgetCalculationType.formula)
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: draft.formulaDays,
                                keyboardType: TextInputType.number,
                                decoration:
                                    const InputDecoration(labelText: '天数'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: draft.formulaDailyCost,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                decoration: const InputDecoration(
                                  labelText: '每日额度',
                                  prefixText: '¥ ',
                                ),
                              ),
                            ),
                          ],
                        ),
                      if (draft.calculationType ==
                          BudgetCalculationType.calendar)
                        TextField(
                          controller: draft.allocations,
                          minLines: 3,
                          maxLines: 7,
                          decoration: const InputDecoration(
                            labelText: '逐日分配',
                            hintText: '2026-07-01, 30.00',
                            helperText: '每行填写“日期, 金额”。创建预算后可继续修改。',
                          ),
                        ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String?>(
                borderRadius: BorderRadius.circular(18),
                        value: draft.categoryId,
                        decoration: const InputDecoration(labelText: '关联分类'),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('不限定分类'),
                          ),
                          ...expenseCategories.map(
                            (category) => DropdownMenuItem<String?>(
                              value: category.id,
                              child: Text(category.name),
                            ),
                          ),
                        ],
                        onChanged: (value) {
                          setState(() => draft.categoryId = value);
                        },
                      ),
                    ],
                  ),
                ),
              );
            }),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _save,
            icon: const Icon(QingheIcons.save_outlined),
            label: const Text('保存模板'),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    final store = LedgerScope.read(context);
    final name = nameController.text.trim();
    final rawTotal = moneyFromYuan(totalController.text);
    final items = <BudgetTemplateItem>[];
    for (var index = 0; index < drafts.length; index++) {
      final draft = drafts[index];
      final itemName = draft.name.text.trim();
      final allocations = <BudgetAllocation>[];
      var amount = 0;
      var formulaDays = 0;
      var formulaDailyCost = 0;
      switch (draft.calculationType) {
        case BudgetCalculationType.manual:
          amount = moneyFromYuan(draft.amount.text);
          break;
        case BudgetCalculationType.formula:
          formulaDays = int.tryParse(draft.formulaDays.text.trim()) ?? 0;
          formulaDailyCost = moneyFromYuan(draft.formulaDailyCost.text);
          amount = formulaDays * formulaDailyCost;
          break;
        case BudgetCalculationType.calendar:
          for (final line in draft.allocations.text
              .split('\n')
              .map((value) => value.trim())
              .where((value) => value.isNotEmpty)) {
            final parts = line.split(RegExp(r'[,，\s]+'));
            final date = parts.isEmpty ? null : DateTime.tryParse(parts.first);
            final value = parts.length < 2 ? 0 : moneyFromYuan(parts[1]);
            if (date == null || value <= 0) {
              _message('第 ${index + 1} 个小项存在无效日历分配：$line');
              return;
            }
            allocations.add(BudgetAllocation(date: date, amount: value));
          }
          amount = allocations.fold<int>(0, (sum, item) => sum + item.amount);
          break;
      }
      if (amount <= 0 && itemName.isEmpty) continue;
      if (amount <= 0 || itemName.isEmpty) {
        _message('第 ${index + 1} 个小项需要填写名称和有效额度');
        return;
      }
      final category = store.categoryById(draft.categoryId ?? '');
      items.add(
        BudgetTemplateItem(
          name: itemName,
          amount: amount,
          categoryId: draft.categoryId,
          icon: category?.icon ?? 'category',
          color: _templateColor(index, category),
          calculationType: draft.calculationType,
          formulaDays: formulaDays,
          formulaDailyCost: formulaDailyCost,
          allocations: allocations,
        ),
      );
    }
    final itemTotal = items.fold<int>(0, (sum, item) => sum + item.amount);
    final total = max(rawTotal, itemTotal);
    if (name.isEmpty || total <= 0) {
      _message('请填写模板名称和有效总额');
      return;
    }
    final existing = widget.existing;
    final next = BudgetTemplate(
      id: existing?.id ?? newId(),
      name: name,
      totalAmount: total,
      items: items,
      createdAt: existing?.createdAt ?? DateTime.now(),
    );
    if (existing == null) {
      await store.addBudgetTemplate(next);
    } else {
      await store.updateBudgetTemplate(next);
    }
    if (mounted) Navigator.pop(context);
  }

  int _templateColor(int index, Category? category) {
    const colors = [
      0xFFFFA86B,
      0xFF65A9E8,
      0xFF67B99A,
      0xFFAD86E8,
      0xFFF0788C,
      0xFFE5B74F,
    ];
    if (category?.id == 'food') return colors[0];
    if (category?.id == 'transport') return colors[1];
    return colors[index % colors.length];
  }

  void _message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value)),
    );
  }
}

class _TemplateItemDraft {
  _TemplateItemDraft({
    required this.name,
    required this.amount,
    required this.categoryId,
    required this.calculationType,
    required this.formulaDays,
    required this.formulaDailyCost,
    required this.allocations,
  });

  factory _TemplateItemDraft.empty() => _TemplateItemDraft(
        name: TextEditingController(),
        amount: TextEditingController(),
        categoryId: null,
        calculationType: BudgetCalculationType.manual,
        formulaDays: TextEditingController(),
        formulaDailyCost: TextEditingController(),
        allocations: TextEditingController(),
      );

  factory _TemplateItemDraft.fromItem(BudgetTemplateItem item) =>
      _TemplateItemDraft(
        name: TextEditingController(text: item.name),
        amount: TextEditingController(
          text: (item.amount / 100).toStringAsFixed(2),
        ),
        categoryId: item.categoryId,
        calculationType: item.calculationType,
        formulaDays: TextEditingController(
          text: item.formulaDays == 0 ? '' : '${item.formulaDays}',
        ),
        formulaDailyCost: TextEditingController(
          text: item.formulaDailyCost == 0
              ? ''
              : (item.formulaDailyCost / 100).toStringAsFixed(2),
        ),
        allocations: TextEditingController(
          text: item.allocations
              .map(
                (allocation) =>
                    '${_templateDate(allocation.date)}, '
                    '${(allocation.amount / 100).toStringAsFixed(2)}',
              )
              .join('\n'),
        ),
      );

  final TextEditingController name;
  final TextEditingController amount;
  final TextEditingController formulaDays;
  final TextEditingController formulaDailyCost;
  final TextEditingController allocations;
  String? categoryId;
  BudgetCalculationType calculationType;

  void dispose() {
    name.dispose();
    amount.dispose();
    formulaDays.dispose();
    formulaDailyCost.dispose();
    allocations.dispose();
  }
}

String _templateDate(DateTime value) =>
    '${value.year}-${value.month.toString().padLeft(2, '0')}-'
    '${value.day.toString().padLeft(2, '0')}';
