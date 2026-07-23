import 'package:flutter/material.dart';

import '../../core/qinghe_icons.dart';
import '../../models/entities.dart';
import '../../state/ledger_scope.dart';
import '../../widgets/qinghe_icon_picker.dart';
import '../../widgets/qinghe_widgets.dart';

class CategoryManagerPage extends StatefulWidget {
  const CategoryManagerPage({super.key});

  @override
  State<CategoryManagerPage> createState() => _CategoryManagerPageState();
}

class _CategoryManagerPageState extends State<CategoryManagerPage> {
  EntryType type = EntryType.expense;

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final categories = store.categories
        .where((category) => category.type == type)
        .toList();
    final tagCounts = <String, int>{};
    for (final entry in store.entries) {
      for (final tag in entry.tags) {
        tagCounts.update(tag, (value) => value + 1, ifAbsent: () => 1);
      }
    }
    final sortedTags = tagCounts.entries.toList()
      ..sort((left, right) => right.value.compareTo(left.value));

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text(
          '分类与标签',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            tooltip: '新增分类',
            onPressed: () => _editCategory(context),
            icon: const Icon(QingheIcons.add),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 120),
        children: [
          SegmentedButton<EntryType>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                value: EntryType.expense,
                label: Text('支出分类'),
                icon: Icon(QingheIcons.expense),
              ),
              ButtonSegment(
                value: EntryType.income,
                label: Text('收入分类'),
                icon: Icon(QingheIcons.income),
              ),
            ],
            selected: {type},
            onSelectionChanged: (values) => setState(() => type = values.first),
          ),
          const SizedBox(height: 14),
          GlassPanel(
            padding: EdgeInsets.zero,
            child: Column(
              children: categories.map((category) {
                final entryCount = store.entries
                    .where((entry) => entry.categoryId == category.id)
                    .length;
                final budgetCount = store.budgetItems
                    .where((item) => item.categoryId == category.id)
                    .length;
                final templateCount = store.budgetTemplates
                    .expand((template) => template.items)
                    .where((item) => item.categoryId == category.id)
                    .length;
                return ListTile(
                  leading: CircleAvatar(
                    child: Icon(iconFromName(category.icon), size: 20),
                  ),
                  title: Text(
                    category.name,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    '${category.isCustom ? '自定义' : '内置'} · '
                    '$entryCount 笔流水 · '
                    '${budgetCount + templateCount} 个预算引用',
                  ),
                  trailing: category.isCustom
                      ? PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'edit') {
                              _editCategory(context, existing: category);
                            } else if (value == 'delete') {
                              _deleteCategory(context, category);
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'edit', child: Text('编辑')),
                            PopupMenuItem(value: 'delete', child: Text('删除')),
                          ],
                        )
                      : const Icon(QingheIcons.shield, size: 18),
                  onTap: category.isCustom
                      ? () => _editCategory(context, existing: category)
                      : null,
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => _editCategory(context),
            icon: const Icon(QingheIcons.addCircle),
            label: Text('新增${type == EntryType.expense ? '支出' : '收入'}分类'),
          ),
          const SectionHeader('标签使用情况'),
          if (sortedTags.isEmpty)
            const GlassPanel(
              child: Center(
                child: Text('还没有流水标签，可在记账页面输入逗号分隔的标签。'),
              ),
            )
          else
            GlassPanel(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: sortedTags
                    .map(
                      (entry) => Chip(
                        avatar: CircleAvatar(
                          child: Text('${entry.value}'),
                        ),
                        label: Text(entry.key),
                      ),
                    )
                    .toList(),
              ),
            ),
          const SectionHeader('管理规则'),
          const GlassPanel(
            child: Text(
              '内置分类用于保证旧备份和默认统计口径稳定，因此不能删除。自定义分类在仍被流水、预算小项或预算模板使用时也不会被删除。标签直接保存在流水中，不维护独立主表；删除标签需要编辑对应流水。',
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editCategory(
    BuildContext context, {
    Category? existing,
  }) async {
    final store = LedgerScope.read(context);
    final controller = TextEditingController(text: existing?.name ?? '');
    var selectedType = existing?.type ?? type;
    var selectedIcon = existing?.icon ?? 'category';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(existing == null ? '新增分类' : '编辑分类'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: controller,
                  autofocus: true,
                  decoration: const InputDecoration(labelText: '分类名称'),
                ),
                const SizedBox(height: 12),
                if (existing == null)
                  SegmentedButton<EntryType>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: EntryType.expense, label: Text('支出')),
                      ButtonSegment(value: EntryType.income, label: Text('收入')),
                    ],
                    selected: {selectedType},
                    onSelectionChanged: (values) {
                      setDialogState(() => selectedType = values.first);
                    },
                  ),
                const SizedBox(height: 14),
                QingheIconPicker(
                  selectedKey: selectedIcon,
                  onSelected: (value) =>
                      setDialogState(() => selectedIcon = value),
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
              child: const Text('保存'),
            ),
          ],
        ),
      ),
    );
    final name = controller.text.trim();
    controller.dispose();
    if (confirmed != true || name.isEmpty || !context.mounted) return;

    if (existing == null) {
      await store.addCategory(
        Category(
          id: newId(),
          name: name,
          icon: selectedIcon,
          type: selectedType,
          isCustom: true,
        ),
      );
      if (mounted) setState(() => type = selectedType);
    } else {
      final updated = await store.updateCategory(
        existing.copyWith(name: name, icon: selectedIcon),
      );
      if (!updated && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('分类名称为空、重复或不可编辑')),
        );
      }
    }
  }

  Future<void> _deleteCategory(
    BuildContext context,
    Category category,
  ) async {
    final deleted = await LedgerScope.read(context).deleteCategory(category.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          deleted
              ? '已删除分类“${category.name}”'
              : '分类仍被流水、预算或模板使用，不能删除',
        ),
      ),
    );
  }
}
