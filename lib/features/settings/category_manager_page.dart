import 'package:flutter/material.dart';

import '../../core/qinghe_icons.dart';
import '../../core/qinghe_motion.dart';
import '../../models/entities.dart';
import '../../state/ledger_scope.dart';
import '../../widgets/qinghe_icon_picker.dart';
import '../../widgets/qinghe_widgets.dart';

class CategoryManagerPage extends StatefulWidget {
  const CategoryManagerPage({super.key, this.focusTags = false});

  final bool focusTags;

  @override
  State<CategoryManagerPage> createState() => _CategoryManagerPageState();
}

class _CategoryManagerPageState extends State<CategoryManagerPage> {
  static const int _tagPageSize = 18;

  EntryType type = EntryType.expense;
  int tagPage = 0;
  final GlobalKey tagsSectionKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    if (widget.focusTags) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final target = tagsSectionKey.currentContext;
        if (target != null) {
          Scrollable.ensureVisible(
            target,
            duration: QingheMotion.page,
            curve: QingheMotion.enter,
            alignment: .08,
          );
        }
      });
    }
  }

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
      ..sort((left, right) {
        final byCount = right.value.compareTo(left.value);
        return byCount == 0 ? left.key.compareTo(right.key) : byCount;
      });
    final tagPageCount = sortedTags.isEmpty
        ? 1
        : (sortedTags.length / _tagPageSize).ceil();
    final resolvedTagPage = tagPage.clamp(0, tagPageCount - 1);
    final tagStart = resolvedTagPage * _tagPageSize;
    final pageTags = sortedTags
        .skip(tagStart)
        .take(_tagPageSize)
        .toList(growable: false);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: Text(
          widget.focusTags ? '标签管理' : '分类与标签',
          style: TextStyle(fontWeight: FontWeight.w700),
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
                    style: const TextStyle(fontWeight: FontWeight.w700),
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
          const SizedBox(height: 18),
          CompactSectionTitle(
            key: tagsSectionKey,
            title: '标签使用情况',
            infoTitle: '标签如何管理？',
            infoMessage: '标签直接保存在流水中，不维护独立主表。这里按使用次数分页展示；如需删除某个标签，请编辑使用该标签的流水。',
          ),
          const SizedBox(height: 8),
          if (sortedTags.isEmpty)
            const GlassPanel(
              child: Center(
                child: Text('还没有流水标签，可在记账页面输入逗号分隔的标签。'),
              ),
            )
          else
            GlassPanel(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: pageTags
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
                  if (tagPageCount > 1) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        IconButton(
                          tooltip: '上一页',
                          onPressed: resolvedTagPage == 0
                              ? null
                              : () => setState(() => tagPage = resolvedTagPage - 1),
                          icon: const Icon(QingheIcons.chevron_left),
                        ),
                        Expanded(
                          child: Text(
                            '第 ${resolvedTagPage + 1} / $tagPageCount 页 · '
                            '共 ${sortedTags.length} 个标签',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.labelMedium,
                          ),
                        ),
                        IconButton(
                          tooltip: '下一页',
                          onPressed: resolvedTagPage >= tagPageCount - 1
                              ? null
                              : () => setState(() => tagPage = resolvedTagPage + 1),
                          icon: const Icon(QingheIcons.chevron_right),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 18),
          const CompactSectionTitle(
            title: '管理规则',
            infoTitle: '为什么有些分类不能删除？',
            infoMessage: '内置分类用于保证旧备份和默认统计口径稳定。自定义分类若仍被流水、预算小项或预算模板引用，也会被保护，避免数据出现悬空引用。',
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
