import 'package:flutter/material.dart';

import '../../core/qinghe_icons.dart';
import '../../state/ledger_scope.dart';
import 'category_manager_page.dart';
import 'preferences_page.dart';
import 'settings_hubs.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: const Text(
          '设置',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            tooltip: '搜索设置',
            onPressed: () => showSearch<Object?>(
              context: context,
              delegate: _SettingsSearchDelegate(),
            ),
            icon: const Icon(QingheIcons.search),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
        children: [
          _LedgerIdentityCard(
            title: store.username.trim().isEmpty ? '青禾账本' : store.username,
            subtitle: '专注记录每一笔，掌控生活节奏',
            onTap: () => _editProfile(context),
          ),
          const SizedBox(height: 16),
          const _SettingsSectionLabel('账户与数据'),
          _SettingsGroup(
            children: [
              _SettingsRow(
                icon: QingheIcons.lock,
                title: '账户与安全',
                onTap: () => _push(context, const FinanceDataSettingsPage()),
              ),
              _SettingsRow(
                icon: QingheIcons.database,
                title: '数据备份与恢复',
                onTap: () => _push(context, const BackupMaintenanceSettingsPage()),
              ),
              _SettingsRow(
                icon: QingheIcons.upload,
                title: '导入与导出',
                onTap: () => _push(context, const FinanceDataSettingsPage()),
              ),
              _SettingsRow(
                icon: QingheIcons.pickerDevices,
                title: '多设备同步',
                value: '已开启',
                onTap: () => _push(context, const FinanceDataSettingsPage()),
              ),
            ],
          ),
          const _SettingsSectionLabel('记账设置'),
          _SettingsGroup(
            children: [
              _SettingsRow(
                icon: QingheIcons.preferences,
                title: '记账偏好',
                onTap: () => _push(context, const PreferencesPage()),
              ),
              _SettingsRow(
                icon: QingheIcons.category_outlined,
                title: '分类管理',
                onTap: () => _push(context, const CategoryManagerPage()),
              ),
              _SettingsRow(
                icon: QingheIcons.tag,
                title: '标签管理',
                onTap: () => _push(context, const FinanceDataSettingsPage()),
              ),
              _SettingsRow(
                icon: QingheIcons.calculator,
                title: '预算设置',
                onTap: () => LedgerScope.read(context).setTab(2),
              ),
            ],
          ),
          const _SettingsSectionLabel('个性化'),
          _SettingsGroup(
            children: [
              _SettingsRow(
                icon: QingheIcons.palette,
                title: '主题模式',
                value: '跟随系统',
                onTap: () => _push(context, const AppearanceSettingsPage()),
              ),
              _SettingsRow(
                icon: QingheIcons.settings,
                title: '通用设置',
                onTap: () => _push(context, const AppearanceSettingsPage()),
              ),
              _SettingsRow(
                icon: QingheIcons.info,
                title: '关于青禾',
                onTap: () => _push(context, const AboutSettingsHubPage()),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _push(BuildContext context, Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  Future<void> _editProfile(BuildContext context) async {
    final store = LedgerScope.read(context);
    final nameController = TextEditingController(text: store.username);
    final tagController = TextEditingController(text: store.profileTags.join('、'));
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          MediaQuery.viewInsetsOf(sheetContext).bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '编辑本地档案',
              style: Theme.of(sheetContext).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: '名称'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: tagController,
              decoration: const InputDecoration(labelText: '标签（顿号或逗号分隔）'),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.pop(sheetContext, true),
                child: const Text('保存'),
              ),
            ),
          ],
        ),
      ),
    );
    if (confirmed == true) {
      await store.updateLocalProfile(
        name: nameController.text,
        tags: tagController.text
            .split(RegExp(r'[,，、]'))
            .map((item) => item.trim())
            .where((item) => item.isNotEmpty)
            .toList(),
      );
    }
    nameController.dispose();
    tagController.dispose();
  }
}

class _LedgerIdentityCard extends StatelessWidget {
  const _LedgerIdentityCard({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: .55),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: scheme.primary,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(
                  QingheIcons.leaf,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 3),
                    Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              const Icon(QingheIcons.chevron_right, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsSectionLabel extends StatelessWidget {
  const _SettingsSectionLabel(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 3, 4, 7),
        child: Text(
          title,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
        ),
      );
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.children});

  final List<_SettingsRow> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: .55),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: children.indexed.map((row) {
          final index = row.$1;
          final child = row.$2;
          return Column(
            children: [
              child,
              if (index != children.length - 1)
                Divider(
                  height: 1,
                  indent: 48,
                  color: scheme.outlineVariant.withValues(alpha: .45),
                ),
            ],
          );
        }).toList(growable: false),
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.value,
  });

  final IconData icon;
  final String title;
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      dense: true,
      minVerticalPadding: 11,
      contentPadding: const EdgeInsets.symmetric(horizontal: 13),
      leading: Icon(icon, size: 20, color: scheme.primary),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (value != null)
            Text(
              value!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
            ),
          const SizedBox(width: 5),
          const Icon(QingheIcons.chevron_right, size: 17),
        ],
      ),
      onTap: onTap,
    );
  }
}

class _SettingsSearchDelegate extends SearchDelegate<Object?> {
  static const items = <String>[
    '账户与安全',
    '数据备份与恢复',
    '导入与导出',
    '多设备同步',
    '记账偏好',
    '分类管理',
    '标签管理',
    '预算设置',
    '主题模式',
    '通用设置',
    '关于青禾',
  ];

  @override
  String get searchFieldLabel => '搜索设置';

  @override
  List<Widget>? buildActions(BuildContext context) => [
        if (query.isNotEmpty)
          IconButton(
            onPressed: () => query = '',
            icon: const Icon(QingheIcons.close),
          ),
      ];

  @override
  Widget? buildLeading(BuildContext context) => IconButton(
        onPressed: () => close(context, null),
        icon: const Icon(QingheIcons.chevron_left),
      );

  @override
  Widget buildResults(BuildContext context) => buildSuggestions(context);

  @override
  Widget buildSuggestions(BuildContext context) {
    final normalized = query.trim().toLowerCase();
    final results = items
        .where((item) => normalized.isEmpty || item.toLowerCase().contains(normalized))
        .toList(growable: false);
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: results.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) => ListTile(
        leading: const Icon(QingheIcons.search),
        title: Text(results[index]),
        onTap: () => close(context, null),
      ),
    );
  }
}
