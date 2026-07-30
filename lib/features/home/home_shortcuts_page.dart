import 'package:flutter/material.dart';

import '../../core/qinghe_icons.dart';
import '../../core/qinghe_motion.dart';

class HomeShortcutItem {
  const HomeShortcutItem({
    required this.id,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final String id;
  final IconData icon;
  final String title;
  final String subtitle;
}

const homeShortcutCatalog = <HomeShortcutItem>[
  HomeShortcutItem(
    id: 'goals',
    icon: QingheIcons.savings_outlined,
    title: '存钱目标',
    subtitle: '设置目标计划',
  ),
  HomeShortcutItem(
    id: 'reports',
    icon: QingheIcons.assessment_outlined,
    title: '报告中心',
    subtitle: '查看收支报告',
  ),
  HomeShortcutItem(
    id: 'wallets',
    icon: QingheIcons.account_balance_wallet_outlined,
    title: '钱包管理',
    subtitle: '管理我的钱包',
  ),
  HomeShortcutItem(
    id: 'import',
    icon: QingheIcons.download,
    title: '导入流水',
    subtitle: '批量导入数据',
  ),
  HomeShortcutItem(
    id: 'calendar',
    icon: QingheIcons.calendar_month_outlined,
    title: '收支日历',
    subtitle: '查看日历视图',
  ),
  HomeShortcutItem(
    id: 'reimbursements',
    icon: QingheIcons.request_quote_outlined,
    title: '待报销',
    subtitle: '管理报销事项',
  ),
  HomeShortcutItem(
    id: 'entry',
    icon: QingheIcons.edit_note_rounded,
    title: '记一笔',
    subtitle: '快速记录收支',
  ),
  HomeShortcutItem(
    id: 'budgets',
    icon: QingheIcons.calculator,
    title: '预算管理',
    subtitle: '制定与管理预算',
  ),
  HomeShortcutItem(
    id: 'analytics',
    icon: QingheIcons.analytics,
    title: '数据分析',
    subtitle: '多维度分析趋势',
  ),
  HomeShortcutItem(
    id: 'categories',
    icon: QingheIcons.category_outlined,
    title: '分类管理',
    subtitle: '管理收支分类',
  ),
  HomeShortcutItem(
    id: 'settings',
    icon: QingheIcons.settings,
    title: '设置',
    subtitle: '偏好与数据维护',
  ),
];

class HomeShortcutCatalogPage extends StatelessWidget {
  const HomeShortcutCatalogPage({super.key});

  @override
  Widget build(BuildContext context) {
    final groups = <String, List<HomeShortcutItem>>{
      '资金与资产': homeShortcutCatalog
          .where((item) => const ['wallets', 'goals', 'reimbursements'].contains(item.id))
          .toList(),
      '记录与导入': homeShortcutCatalog
          .where((item) => const ['entry', 'import', 'calendar'].contains(item.id))
          .toList(),
      '复盘与分析': homeShortcutCatalog
          .where((item) => const ['reports', 'analytics', 'budgets'].contains(item.id))
          .toList(),
      '管理': homeShortcutCatalog
          .where((item) => const ['categories', 'settings'].contains(item.id))
          .toList(),
    };
    return Scaffold(
      appBar: AppBar(title: const Text('全部入口')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              '按使用频率选择功能，也可以在首页“管理”中调整六个快捷入口。',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          for (final group in groups.entries) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(2, 12, 2, 7),
              child: Text(
                group.key,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: Theme.of(context)
                      .colorScheme
                      .outlineVariant
                      .withValues(alpha: .58),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: group.value.indexed.map((row) {
                  final index = row.$1;
                  final item = row.$2;
                  return Column(
                    children: [
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 3,
                        ),
                        leading: _ShortcutIcon(item: item),
                        title: Text(
                          item.title,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(item.subtitle),
                        trailing: const Icon(QingheIcons.chevron_right, size: 18),
                        onTap: () => Navigator.pop(context, item.id),
                      ),
                      if (index != group.value.length - 1)
                        Divider(
                          height: 1,
                          indent: 62,
                          color: Theme.of(context)
                              .colorScheme
                              .outlineVariant
                              .withValues(alpha: .48),
                        ),
                    ],
                  );
                }).toList(growable: false),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class HomeShortcutManagerPage extends StatefulWidget {
  const HomeShortcutManagerPage({
    super.key,
    required this.initialIds,
  });

  final List<String> initialIds;

  @override
  State<HomeShortcutManagerPage> createState() =>
      _HomeShortcutManagerPageState();
}

class _HomeShortcutManagerPageState extends State<HomeShortcutManagerPage> {
  late List<String> selected;

  @override
  void initState() {
    super.initState();
    selected = [...widget.initialIds];
  }

  HomeShortcutItem _item(String id) =>
      homeShortcutCatalog.firstWhere((item) => item.id == id);

  @override
  Widget build(BuildContext context) {
    final available = homeShortcutCatalog
        .where((item) => !selected.contains(item.id))
        .toList(growable: false);
    return Scaffold(
      appBar: AppBar(
        title: const Text('管理快捷入口'),
        actions: [
          TextButton(
            onPressed: selected.isEmpty
                ? null
                : () => Navigator.pop(context, selected.take(6).toList()),
            child: const Text('完成'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
        children: [
          Text(
            '首页最多显示 6 个入口，长按拖动排序。',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 14),
          Text(
            '当前显示',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: Theme.of(context)
                    .colorScheme
                    .outlineVariant
                    .withValues(alpha: .58),
              ),
            ),
            child: ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              itemCount: selected.length,
              proxyDecorator: (child, index, animation) {
                return AnimatedBuilder(
                  animation: animation,
                  builder: (context, _) {
                    final progress = QingheMotion.enter.transform(
                      animation.value,
                    );
                    return Transform.scale(
                      scale: 1 + .03 * progress,
                      child: Material(
                        elevation: 8 * progress,
                        shadowColor: Colors.black.withValues(alpha: .16),
                        borderRadius: BorderRadius.circular(16),
                        color: Theme.of(context).colorScheme.surface,
                        child: child,
                      ),
                    );
                  },
                );
              },
              onReorder: (oldIndex, newIndex) {
                setState(() {
                  if (newIndex > oldIndex) newIndex--;
                  final id = selected.removeAt(oldIndex);
                  selected.insert(newIndex, id);
                });
              },
              itemBuilder: (context, index) {
                final item = _item(selected[index]);
                return Column(
                  key: ValueKey(item.id),
                  children: [
                    ListTile(
                      leading: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: '移除',
                            onPressed: () => setState(() => selected.remove(item.id)),
                            icon: Icon(
                              QingheIcons.delete_outline,
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                          _ShortcutIcon(item: item),
                        ],
                      ),
                      title: Text(
                        item.title,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(item.subtitle),
                      trailing: ReorderableDragStartListener(
                        index: index,
                        child: const Padding(
                          padding: EdgeInsets.all(10),
                          child: Icon(QingheIcons.sort_rounded),
                        ),
                      ),
                    ),
                    if (index != selected.length - 1)
                      Divider(
                        height: 1,
                        indent: 76,
                        color: Theme.of(context)
                            .colorScheme
                            .outlineVariant
                            .withValues(alpha: .45),
                      ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 18),
          Text(
            '可添加入口',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 2.65,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemCount: available.length,
            itemBuilder: (context, index) {
              final item = available[index];
              return OutlinedButton.icon(
                onPressed: selected.length >= 6
                    ? null
                    : () => setState(() => selected.add(item.id)),
                icon: Icon(item.icon, size: 19),
                label: Text(item.title),
              );
            },
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => setState(() {
                    selected = [
                      'goals',
                      'reports',
                      'wallets',
                      'import',
                      'calendar',
                      'reimbursements',
                    ];
                  }),
                  child: const Text('恢复默认'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: selected.isEmpty
                      ? null
                      : () => Navigator.pop(context, selected.take(6).toList()),
                  child: const Text('保存设置'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ShortcutIcon extends StatelessWidget {
  const _ShortcutIcon({required this.item});

  final HomeShortcutItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary.withValues(alpha: .10),
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: Icon(item.icon, size: 21, color: Theme.of(context).colorScheme.primary),
    );
  }
}
