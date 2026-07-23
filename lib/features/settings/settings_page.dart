import 'package:flutter/material.dart';

import '../../core/qinghe_icons.dart';
import '../../state/ledger_scope.dart';
import '../../widgets/qinghe_widgets.dart';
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
        title: const Text('设置'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 92),
        children: [
          GlassPanel(
            onTap: () => _editProfile(context),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  child: Text(
                    store.username.trim().isEmpty ? '青' : store.username.trim()[0],
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(store.username, style: const TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text(
                        store.profileTags.isEmpty
                            ? '本地档案 · 点击编辑'
                            : store.profileTags.join(' · '),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const Icon(QingheIcons.next),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _CategoryTile(
            icon: QingheIcons.wallet,
            title: '账本与数据',
            subtitle: '钱包、流水导入、分类、目标和预算档案',
            page: const FinanceDataSettingsPage(),
          ),
          _CategoryTile(
            icon: QingheIcons.palette,
            title: '外观与交互',
            subtitle: '主题、图标、密度、动画和隐私显示',
            page: const AppearanceSettingsPage(),
          ),
          _CategoryTile(
            icon: QingheIcons.analytics,
            title: '分析与报告',
            subtitle: '统计口径、默认范围和报告中心',
            page: const AnalysisReportSettingsPage(),
          ),
          _CategoryTile(
            icon: QingheIcons.database,
            title: '备份与维护',
            subtitle: '.qinghe 备份、恢复和数据健康检查',
            page: const BackupMaintenanceSettingsPage(),
          ),
          _CategoryTile(
            icon: QingheIcons.info,
            title: '关于与许可',
            subtitle: '版本、隐私、鸣谢和开源许可',
            page: const AboutSettingsHubPage(),
          ),
        ],
      ),
    );
  }

  Future<void> _editProfile(BuildContext context) async {
    final store = LedgerScope.read(context);
    final nameController = TextEditingController(text: store.username);
    final tagController = TextEditingController(text: store.profileTags.join('、'));
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('编辑本地档案'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: '名称'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: tagController,
              decoration: const InputDecoration(labelText: '标签（顿号或逗号分隔）'),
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
            child: const Text('保存'),
          ),
        ],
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

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.page,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget page;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassPanel(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => page),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(14),
              ),
              child: AnimatedMetricIcon(icon: icon),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 3),
                  Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            const Icon(QingheIcons.next),
          ],
        ),
      ),
    );
  }
}
