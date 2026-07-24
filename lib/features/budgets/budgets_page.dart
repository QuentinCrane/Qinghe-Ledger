import 'package:flutter/material.dart';
import '../../core/qinghe_icons.dart';

import '../../models/entities.dart';
import '../../state/ledger_scope.dart';
import '../../state/ledger_store.dart';
import '../../widgets/qinghe_icon_picker.dart';
import '../../widgets/qinghe_widgets.dart';
import 'budget_settlement_page.dart';
import 'budget_templates_page.dart';

class BudgetsPage extends StatelessWidget {
  const BudgetsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final active = store.budgets
        .where((budget) => budget.status == BudgetStatus.active)
        .toList()
      ..sort((left, right) => left.end.compareTo(right.end));
    final archived = store.budgets
        .where((budget) => budget.status == BudgetStatus.archived)
        .toList()
      ..sort((left, right) => right.end.compareTo(left.end));

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: const Text(
          '预算',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            tooltip: '预算模板',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const BudgetTemplatesPage()),
            ),
            icon: const Icon(QingheIcons.dashboard_customize_outlined),
          ),
          IconButton(
            tooltip: '结算档案',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const BudgetSettlementsPage()),
            ),
            icon: const Icon(QingheIcons.inventory_2_outlined),
          ),
          IconButton(
            tooltip: '新建预算',
            onPressed: () => _editBudget(context),
            icon: const Icon(QingheIcons.add),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
        children: [
          if (active.isEmpty)
            EmptyState(
              icon: QingheIcons.pie_chart_outline,
              title: '没有进行中的预算',
              message: '建立月度或自定义预算，追踪扣除已报销金额后的净消耗。',
              action: '新建预算',
              onAction: () => _editBudget(context),
            )
          else
            ...active.map(
              (budget) => _BudgetCard(
                budget: budget,
                onEdit: () => _editBudget(context, budget: budget),
              ),
            ),
          if (archived.isNotEmpty) ...[
            const SectionHeader('已归档'),
            ...archived.map(
              (budget) => _BudgetCard(
                budget: budget,
                onEdit: () => _editBudget(context, budget: budget),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _editBudget(
    BuildContext context, {
    Budget? budget,
  }) async {
    final store = LedgerScope.read(context);
    final now = DateTime.now();
    final nameController = TextEditingController(
      text: budget?.name ?? '${now.year}年${now.month}月预算',
    );
    final amountController = TextEditingController(
      text: budget == null
          ? '3000'
          : (budget.totalAmount / 100).toStringAsFixed(2),
    );
    var start = budget?.start ?? DateTime(now.year, now.month);
    var end = budget?.end ??
        DateTime(now.year, now.month + 1)
            .subtract(const Duration(microseconds: 1));

    final confirmed = await showQingheFormSheet<bool>(
      context: context,
      title: budget == null ? '新建预算' : '编辑预算',
      heightFactor: .82,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => ListView(
          padding: EdgeInsets.fromLTRB(
            20,
            18,
            20,
            MediaQuery.viewInsetsOf(sheetContext).bottom + 24,
          ),
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: '名称'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: amountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: '总额',
                prefixText: '¥ ',
              ),
            ),
            const SizedBox(height: 14),
            GlassPanel(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(QingheIcons.calendar_today_outlined),
                    title: const Text('开始日期'),
                    subtitle: Text(_date(start)),
                    trailing: const Icon(QingheIcons.next),
                    onTap: () async {
                      final value = await showDatePicker(
                        context: sheetContext,
                        initialDate: start,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (value != null) setSheetState(() => start = value);
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(QingheIcons.event_available_outlined),
                    title: const Text('结束日期'),
                    subtitle: Text(_date(end)),
                    trailing: const Icon(QingheIcons.next),
                    onTap: () async {
                      final value = await showDatePicker(
                        context: sheetContext,
                        initialDate: end,
                        firstDate: start,
                        lastDate: DateTime(2100),
                      );
                      if (value != null) {
                        setSheetState(
                          () => end = DateTime(
                            value.year,
                            value.month,
                            value.day,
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
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => Navigator.pop(sheetContext, true),
                icon: const Icon(QingheIcons.check, size: 18),
                label: const Text('保存预算'),
              ),
            ),
          ],
        ),
      ),
    );

    final name = nameController.text.trim();
    final total = moneyFromYuan(amountController.text);
    nameController.dispose();
    amountController.dispose();
    if (confirmed != true || total <= 0 || end.isBefore(start)) return;

    final next = Budget(
      id: budget?.id ?? newId(),
      name: name.isEmpty ? '未命名预算' : name,
      totalAmount: total,
      start: start,
      end: end,
      status: budget?.status ?? BudgetStatus.active,
      createdAt: budget?.createdAt ?? now,
    );
    if (budget == null) {
      await store.addBudget(next);
    } else {
      await store.updateBudget(next);
    }
  }

  static String _date(DateTime value) =>
      '${value.year}-${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
}

class _BudgetCard extends StatelessWidget {
  const _BudgetCard({required this.budget, required this.onEdit});

  final Budget budget;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final spent = store.spentForBudget(budget.id);
    final items = store.budgetItems
        .where((item) => item.budgetId == budget.id)
        .toList();
    final progress = budget.totalAmount == 0 ? 0.0 : spent / budget.totalAmount;
    final settlement = _latestSettlement(store);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: GlassPanel(
        onTap: settlement == null
            ? null
            : () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => BudgetSettlementDetailPage(
                      settlement: settlement,
                    ),
                  ),
                ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            budget.name,
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.w900),
                          ),
                          if (settlement != null)
                            const Chip(
                              visualDensity: VisualDensity.compact,
                              avatar: Icon(QingheIcons.verified_outlined, size: 16),
                              label: Text('已结算'),
                            ),
                        ],
                      ),
                      Text(
                        '${budget.start.month}/${budget.start.day}—'
                        '${budget.end.month}/${budget.end.day}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) async {
                    switch (value) {
                      case 'edit':
                        onEdit();
                        break;
                      case 'item':
                        await _addItem(context);
                        break;
                      case 'template':
                        await _saveTemplate(context);
                        break;
                      case 'settle':
                        await _settle(context);
                        break;
                      case 'settlement':
                        if (settlement != null && context.mounted) {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => BudgetSettlementDetailPage(
                                settlement: settlement,
                              ),
                            ),
                          );
                        }
                        break;
                      case 'restore':
                        await store.updateBudget(
                          budget.copyWith(status: BudgetStatus.active),
                        );
                        break;
                      case 'delete':
                        await _deleteBudget(context);
                        break;
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'edit', child: Text('编辑预算')),
                    if (budget.status == BudgetStatus.active)
                      const PopupMenuItem(value: 'item', child: Text('新增小项')),
                    const PopupMenuItem(
                      value: 'template',
                      child: Text('保存为模板'),
                    ),
                    if (budget.status == BudgetStatus.active)
                      const PopupMenuItem(
                        value: 'settle',
                        child: Text('结算并归档'),
                      ),
                    if (settlement != null)
                      const PopupMenuItem(
                        value: 'settlement',
                        child: Text('查看结算档案'),
                      ),
                    if (budget.status == BudgetStatus.archived)
                      const PopupMenuItem(value: 'restore', child: Text('恢复预算')),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(
                            QingheIcons.delete_outline,
                            size: 19,
                            color: Theme.of(context).colorScheme.error,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            '删除预算',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: MoneyText(spent)),
                Text(
                  spent <= budget.totalAmount
                      ? '剩余 ${moneyText(budget.totalAmount - spent)}'
                      : '超支 ${moneyText(spent - budget.totalAmount)}',
                  style: TextStyle(
                    color: spent > budget.totalAmount
                        ? Theme.of(context).colorScheme.error
                        : null,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ProgressBar(
              value: progress,
              color: progress > 1 ? Theme.of(context).colorScheme.error : null,
            ),
            if (items.isNotEmpty) ...[
              const SizedBox(height: 12),
              ...items.map(
                (item) => _BudgetItemRow(
                  item: item,
                  editable: budget.status == BudgetStatus.active,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  BudgetSettlement? _latestSettlement(LedgerStore store) {
    final matches = store.budgetSettlements
        .where((item) => item.budgetId == budget.id)
        .toList()
      ..sort((left, right) => right.settledAt.compareTo(left.settledAt));
    return matches.isEmpty ? null : matches.first;
  }

  Future<void> _saveTemplate(BuildContext context) async {
    final store = LedgerScope.read(context);
    final controller = TextEditingController(text: '${budget.name}模板');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('保存为预算模板'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: '模板名称'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('保存'),
          ),
        ],
      ),
    );
    final name = controller.text.trim();
    controller.dispose();
    if (confirmed != true) return;
    await store.saveBudgetAsTemplate(budget.id, name: name);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('预算及其小项已保存为模板')),
      );
    }
  }

  Future<void> _settle(BuildContext context) async {
    final store = LedgerScope.read(context);
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('结算并归档预算？'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              '系统会冻结当前预算、原始支出、已报销金额、净消耗和分类构成，生成独立结算档案。',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: '复盘备注（可选）',
                hintText: '例如：餐饮超支来自聚餐，交通控制良好。',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('确认结算'),
          ),
        ],
      ),
    );
    final note = controller.text;
    controller.dispose();
    if (confirmed != true) return;
    final settlement = await store.settleBudget(budget.id, note: note);
    if (context.mounted) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => BudgetSettlementDetailPage(settlement: settlement),
        ),
      );
    }
  }

  Future<void> _deleteBudget(BuildContext context) async {
    final store = LedgerScope.read(context);
    final impact = store.budgetDeleteImpact(budget.id);
    var deleteSettlements = false;

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          final scheme = Theme.of(sheetContext).colorScheme;
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              12,
              20,
              20 + MediaQuery.viewInsetsOf(sheetContext).bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: scheme.outlineVariant,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: scheme.errorContainer,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Icon(
                        QingheIcons.delete_outline,
                        color: scheme.onErrorContainer,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '删除“${impact.budgetName}”？',
                            style: Theme.of(sheetContext)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: 3),
                          const Text('流水和钱包余额不会被删除或改动。'),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Column(
                    children: [
                      _DeleteImpactRow(
                        icon: QingheIcons.receipt_long_outlined,
                        label: '关联流水',
                        value: '${impact.linkedEntryCount} 笔',
                        note: impact.linkedEntryCount == 0
                            ? '没有流水需要处理'
                            : '删除后只解除预算关联',
                      ),
                      const Divider(height: 22),
                      _DeleteImpactRow(
                        icon: QingheIcons.listChecks,
                        label: '预算小项',
                        value: '${impact.itemCount} 个',
                        note: '随预算结构一起删除',
                      ),
                      if (impact.settlementCount > 0) ...[
                        const Divider(height: 22),
                        _DeleteImpactRow(
                          icon: QingheIcons.inventory_2_outlined,
                          label: '结算档案',
                          value: '${impact.settlementCount} 份',
                          note: deleteSettlements ? '将同步删除' : '默认继续保留',
                        ),
                      ],
                    ],
                  ),
                ),
                if (impact.settlementCount > 0) ...[
                  const SizedBox(height: 10),
                  SwitchListTile.adaptive(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    title: const Text('同时删除结算档案'),
                    subtitle: const Text('关闭时，历史结算快照仍可在结算档案中查看。'),
                    value: deleteSettlements,
                    onChanged: (value) =>
                        setSheetState(() => deleteSettlements = value),
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(sheetContext, false),
                        child: const Text('取消'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: scheme.error,
                          foregroundColor: scheme.onError,
                        ),
                        onPressed: () => Navigator.pop(sheetContext, true),
                        child: const Text('确认删除'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );

    if (confirmed != true) return;
    await store.deleteBudget(
      budget.id,
      deleteSettlements: deleteSettlements,
    );
    if (context.mounted) {
      final detached = impact.linkedEntryCount == 0
          ? ''
          : '，${impact.linkedEntryCount} 笔流水已解除关联';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('预算已删除$detached')),
      );
    }
  }

  Future<void> _addItem(BuildContext context) async {
    final store = LedgerScope.read(context);
    final item = await _showBudgetItemEditor(
      context,
      budget: budget,
      categories: store.categories
          .where((category) => category.type == EntryType.expense)
          .toList(growable: false),
    );
    if (item != null) await store.addBudgetItem(item);
  }

  int _categoryColor(String categoryId) {
    const colors = <int>[
      0xFFFFA86B,
      0xFF65A9E8,
      0xFFE789A4,
      0xFF8A7DE0,
      0xFF63BAA5,
      0xFFE5B75D,
    ];
    return colors[categoryId.hashCode.abs() % colors.length];
  }
}

class _DeleteImpactRow extends StatelessWidget {
  const _DeleteImpactRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.note,
  });

  final IconData icon;
  final String label;
  final String value;
  final String note;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 21),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
              Text(note, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w900)),
      ],
    );
  }
}

class _BudgetItemRow extends StatelessWidget {
  const _BudgetItemRow({required this.item, required this.editable});

  final BudgetItem item;
  final bool editable;

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final spent = store.spentForItem(item.id);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        children: [
          Row(
            children: [
              Icon(iconFromName(item.icon), size: 18, color: Color(item.color)),
              const SizedBox(width: 8),
              Expanded(child: Text(item.name)),
              Text(
                '${moneyText(spent)} / ${moneyText(item.amount)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (editable)
                PopupMenuButton<String>(
                  tooltip: '预算小项操作',
                  onSelected: (value) async {
                    if (value == 'edit') {
                      await _edit(context);
                    } else if (value == 'delete') {
                      final deleted = await store.deleteBudgetItem(item.id);
                      if (context.mounted && !deleted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('小项仍有关联流水，不能删除')),
                        );
                      }
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('编辑小项')),
                    PopupMenuItem(value: 'delete', child: Text('删除小项')),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 5),
          ProgressBar(
            value: item.amount == 0 ? 0 : spent / item.amount,
            color: Color(item.color),
          ),
        ],
      ),
    );
  }

  Future<void> _edit(BuildContext context) async {
    final store = LedgerScope.read(context);
    final budget = store.budgetById(item.budgetId);
    if (budget == null) return;
    final updated = await _showBudgetItemEditor(
      context,
      budget: budget,
      categories: store.categories
          .where((category) => category.type == EntryType.expense)
          .toList(growable: false),
      existing: item,
    );
    if (updated != null) await store.updateBudgetItem(updated);
  }
}

Future<BudgetItem?> _showBudgetItemEditor(
  BuildContext context, {
  required Budget budget,
  required List<Category> categories,
  BudgetItem? existing,
}) async {
  final nameController = TextEditingController(text: existing?.name ?? '');
  final amountController = TextEditingController(
    text: existing == null ? '' : (existing.amount / 100).toStringAsFixed(2),
  );
  final daysController = TextEditingController(
    text: existing?.formulaDays == 0 ? '' : '${existing?.formulaDays ?? ''}',
  );
  final dailyCostController = TextEditingController(
    text: existing == null || existing.formulaDailyCost == 0
        ? ''
        : (existing.formulaDailyCost / 100).toStringAsFixed(2),
  );
  final allocationController = TextEditingController(
    text: existing?.allocations
            .map(
              (allocation) =>
                  '${_budgetDate(allocation.date)}, '
                  '${(allocation.amount / 100).toStringAsFixed(2)}',
            )
            .join('\n') ??
        '',
  );
  var selectedCategory = existing?.categoryId ?? '__none__';
  if (selectedCategory != '__none__' &&
      !categories.any((category) => category.id == selectedCategory)) {
    selectedCategory = '__none__';
  }
  var selectedIcon = existing?.icon ?? 'category';
  var calculationType =
      existing?.calculationType ?? BudgetCalculationType.manual;
  String? error;

  BudgetItem? parse() {
    final name = nameController.text.trim();
    final category = selectedCategory == '__none__'
        ? null
        : categories.where((item) => item.id == selectedCategory).firstOrNull;
    final allocations = <BudgetAllocation>[];
    var formulaDays = 0;
    var formulaDailyCost = 0;
    var amount = 0;

    switch (calculationType) {
      case BudgetCalculationType.manual:
        amount = moneyFromYuan(amountController.text);
        if (amount <= 0) {
          error = '手动额度必须大于 0。';
          return null;
        }
        break;
      case BudgetCalculationType.formula:
        formulaDays = int.tryParse(daysController.text.trim()) ?? 0;
        formulaDailyCost = moneyFromYuan(dailyCostController.text);
        amount = formulaDays * formulaDailyCost;
        if (formulaDays <= 0 || formulaDailyCost <= 0 || amount <= 0) {
          error = '请填写正数天数和每日额度。';
          return null;
        }
        break;
      case BudgetCalculationType.calendar:
        final lines = allocationController.text
            .split('\n')
            .map((line) => line.trim())
            .where((line) => line.isNotEmpty);
        for (final line in lines) {
          final parts = line.split(RegExp(r'[,，\s]+'));
          if (parts.length < 2) {
            error = '日历分配格式应为：2026-07-01, 30.00';
            return null;
          }
          final date = DateTime.tryParse(parts.first);
          final value = moneyFromYuan(parts[1]);
          if (date == null || value <= 0) {
            error = '存在无效日期或金额：$line';
            return null;
          }
          final day = DateTime(date.year, date.month, date.day);
          if (day.isBefore(DateTime(
                budget.start.year,
                budget.start.month,
                budget.start.day,
              )) ||
              day.isAfter(DateTime(
                budget.end.year,
                budget.end.month,
                budget.end.day,
              ))) {
            error = '分配日期必须位于预算周期内：$line';
            return null;
          }
          allocations.add(BudgetAllocation(date: day, amount: value));
        }
        amount = allocations.fold<int>(0, (sum, item) => sum + item.amount);
        if (allocations.isEmpty || amount <= 0) {
          error = '至少填写一条有效的日历分配。';
          return null;
        }
        break;
    }

    return BudgetItem(
      id: existing?.id ?? newId(),
      budgetId: budget.id,
      name: name.isEmpty ? category?.name ?? '未命名小项' : name,
      amount: amount,
      categoryId: category?.id,
      icon: selectedIcon,
      color: existing?.color ??
          (category == null ? 0xFF58B89A : _budgetCategoryColor(category.id)),
      calculationType: calculationType,
      formulaDays: formulaDays,
      formulaDailyCost: formulaDailyCost,
      allocations: allocations,
      createdAt: existing?.createdAt ?? DateTime.now(),
    );
  }

  final result = await showQingheFormSheet<BudgetItem>(
    context: context,
    title: existing == null ? '新增预算小项' : '编辑预算小项',
    heightFactor: .92,
    builder: (sheetContext) => StatefulBuilder(
      builder: (sheetContext, setSheetState) => ListView(
        padding: EdgeInsets.fromLTRB(
          20,
          18,
          20,
          MediaQuery.viewInsetsOf(sheetContext).bottom + 24,
        ),
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor:
                    Theme.of(sheetContext).colorScheme.primaryContainer,
                child: Icon(iconFromName(selectedIcon)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '额度、分类和图标都可以独立设置',
                  style: Theme.of(sheetContext).textTheme.bodySmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: nameController,
            decoration: const InputDecoration(labelText: '名称'),
          ),
          const SizedBox(height: 12),
          QingheSelectField<BudgetCalculationType>(
            label: '额度计算方式',
            value: calculationType,
            leading: QingheIcons.calculator,
            options: const [
              QingheSelectOption(
                value: BudgetCalculationType.manual,
                label: '手动填写',
                icon: QingheIcons.edit,
              ),
              QingheSelectOption(
                value: BudgetCalculationType.formula,
                label: '公式：天数 × 每日额度',
                icon: QingheIcons.calculator,
              ),
              QingheSelectOption(
                value: BudgetCalculationType.calendar,
                label: '日历逐日分配',
                icon: QingheIcons.calendar,
              ),
            ],
            onChanged: (value) {
              setSheetState(() {
                calculationType = value;
                error = null;
              });
            },
          ),
          const SizedBox(height: 12),
          if (calculationType == BudgetCalculationType.manual)
            TextField(
              controller: amountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: '额度',
                prefixText: '¥ ',
              ),
            ),
          if (calculationType == BudgetCalculationType.formula)
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: daysController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: '天数'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: dailyCostController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: '每日额度',
                      prefixText: '¥ ',
                    ),
                  ),
                ),
              ],
            ),
          if (calculationType == BudgetCalculationType.calendar)
            TextField(
              controller: allocationController,
              minLines: 4,
              maxLines: 8,
              decoration: const InputDecoration(
                labelText: '逐日分配',
                hintText: '2026-07-01, 30.00\n2026-07-02, 45.00',
                helperText: '每行填写“日期, 金额”，总额自动汇总。',
              ),
            ),
          const SizedBox(height: 12),
          QingheSelectField<String>(
            label: '关联分类',
            value: selectedCategory,
            leading: QingheIcons.category,
            options: [
              const QingheSelectOption(
                value: '__none__',
                label: '不自动关联分类',
                icon: QingheIcons.close,
              ),
              ...categories.map(
                (category) => QingheSelectOption(
                  value: category.id,
                  label: category.name,
                  icon: iconFromName(category.icon),
                ),
              ),
            ],
            onChanged: (value) {
              setSheetState(() {
                selectedCategory = value;
                if (value != '__none__') {
                  final category = categories
                      .where((item) => item.id == value)
                      .firstOrNull;
                  if (category != null &&
                      (existing == null || selectedIcon == existing.icon)) {
                    selectedIcon = category.icon;
                  }
                }
              });
            },
          ),
          const SizedBox(height: 12),
          InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () async {
              final icon = await showQingheIconPickerSheet(
                context: sheetContext,
                selectedKey: selectedIcon,
                title: '选择预算小项图标',
              );
              if (icon != null) setSheetState(() => selectedIcon = icon);
            },
            child: Ink(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
              decoration: BoxDecoration(
                color: Theme.of(sheetContext)
                    .colorScheme
                    .surfaceContainerHighest
                    .withValues(alpha: .55),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: Theme.of(sheetContext)
                      .colorScheme
                      .outlineVariant
                      .withValues(alpha: .48),
                ),
              ),
              child: Row(
                children: [
                  Icon(iconFromName(selectedIcon)),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('小项图标', style: TextStyle(fontSize: 11)),
                        SizedBox(height: 2),
                        Text('点击选择', style: TextStyle(fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                  const Icon(QingheIcons.next, size: 18),
                ],
              ),
            ),
          ),
          if (error != null) ...[
            const SizedBox(height: 10),
            Text(
              error!,
              style: TextStyle(
                color: Theme.of(sheetContext).colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () {
                final parsed = parse();
                if (parsed == null) {
                  setSheetState(() {});
                } else {
                  Navigator.pop(sheetContext, parsed);
                }
              },
              icon: const Icon(QingheIcons.check, size: 18),
              label: const Text('保存小项'),
            ),
          ),
        ],
      ),
    ),
  );

  nameController.dispose();
  amountController.dispose();
  daysController.dispose();
  dailyCostController.dispose();
  allocationController.dispose();
  return result;
}

int _budgetCategoryColor(String categoryId) {
  const colors = <int>[
    0xFFFFA86B,
    0xFF65A9E8,
    0xFFE789A4,
    0xFF8A7DE0,
    0xFF63BAA5,
    0xFFE5B75D,
  ];
  return colors[categoryId.hashCode.abs() % colors.length];
}

String _budgetDate(DateTime value) =>
    '${value.year}-${value.month.toString().padLeft(2, '0')}-'
    '${value.day.toString().padLeft(2, '0')}';

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
