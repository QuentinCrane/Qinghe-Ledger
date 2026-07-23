import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/qinghe_icons.dart';
import '../../models/entities.dart';
import '../../state/ledger_scope.dart';
import '../../widgets/qinghe_widgets.dart';
import '../budgets/budget_settlement_page.dart';
import '../budgets/budget_templates_page.dart';
import '../goals/goals_page.dart';
import '../import/statement_import_page.dart';
import '../reports/reports_page.dart';
import '../wallets/wallets_page.dart';
import 'about_page.dart';
import 'acknowledgements_page.dart';
import 'app_icon_page.dart';
import 'category_manager_page.dart';
import 'data_health_page.dart';
import 'preferences_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final customCategories = store.categories.where((item) => item.isCustom);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text(
          '设置',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
        children: [
          const SectionHeader('本地档案'),
          GlassPanel(
            padding: EdgeInsets.zero,
            child: _SettingTile(
              icon: QingheIcons.person,
              title: store.username,
              subtitle: store.profileTags.isEmpty
                  ? '本地资料 · 未设置标签'
                  : '标签：${store.profileTags.join('、')}',
              onTap: () => _editProfile(context),
            ),
          ),
          const SectionHeader('数据与账户'),
          GlassPanel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _SettingTile(
                  icon: QingheIcons.wallet,
                  title: '钱包管理',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const WalletsPage()),
                  ),
                ),
                _SettingTile(
                  icon: QingheIcons.transactions,
                  title: '导入微信 / 支付宝流水',
                  subtitle: '支持微信 XLSX、支付宝 CSV、标签与分类预览',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const StatementImportPage(),
                    ),
                  ),
                ),
                _SettingTile(
                  icon: QingheIcons.target,
                  title: '存钱目标',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const GoalsPage()),
                  ),
                ),
                _SettingTile(
                  icon: QingheIcons.template,
                  title: '预算模板',
                  subtitle: '管理可重复使用的预算结构',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const BudgetTemplatesPage(),
                    ),
                  ),
                ),
                _SettingTile(
                  icon: QingheIcons.archive,
                  title: '预算结算档案',
                  subtitle: '查看冻结的预算复盘快照',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const BudgetSettlementsPage(),
                    ),
                  ),
                ),
                _SettingTile(
                  icon: QingheIcons.report,
                  title: '报告中心',
                  subtitle: '生成、筛选、对比和导出财务快照',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ReportsPage()),
                  ),
                ),
                _SettingTile(
                  icon: QingheIcons.preferences,
                  title: '记账与分析偏好',
                  subtitle: '默认钱包、分类、分析范围和金额格式',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const PreferencesPage()),
                  ),
                ),
                _SettingTile(
                  icon: QingheIcons.category,
                  title: '分类与标签',
                  subtitle: '使用内置 Phosphor 图标管理分类与标签',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const CategoryManagerPage(),
                    ),
                  ),
                ),
                _SettingTile(
                  icon: QingheIcons.health,
                  title: '数据健康与维护',
                  subtitle: '一致性检查、修复引用和清理重复流水',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const DataHealthPage()),
                  ),
                ),
              ],
            ),
          ),
          const SectionHeader('外观与交互'),
          GlassPanel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _SettingTile(
                  icon: QingheIcons.appIcon,
                  title: '应用图标',
                  subtitle: '8 套 Android 桌面图标可选',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AppIconPage()),
                  ),
                ),
                _SettingTile(
                  icon: QingheIcons.moon,
                  title: '主题模式',
                  subtitle: _labelForThemeMode(store.themeMode),
                  onTap: () => _pickThemeMode(context),
                ),
                if (store.themeMode == 'time')
                  _SettingTile(
                    icon: QingheIcons.calendar,
                    title: '定时深色模式',
                    subtitle: '${store.darkStartTime}—${store.darkEndTime}',
                    onTap: () => _editDarkSchedule(context),
                  ),
                _SettingTile(
                  icon: QingheIcons.palette,
                  title: '主题色',
                  subtitle: _labelForThemeColor(store.themeColor),
                  onTap: () => _pickThemeColor(context),
                ),
                _SettingTile(
                  icon: QingheIcons.layers,
                  title: '视觉强度',
                  subtitle: store.themeIntensity == 'subtle' ? '克制' : '鲜明',
                  onTap: () => _pickThemeIntensity(context),
                ),
                _SettingTile(
                  icon: QingheIcons.density,
                  title: '布局密度',
                  subtitle: store.layoutDensity == 'compact' ? '紧凑' : '标准',
                  onTap: () => _pickLayoutDensity(context),
                ),
                SwitchListTile(
                  secondary: const Icon(QingheIcons.sound),
                  title: const Text('操作提示音'),
                  subtitle: const Text('新增流水时播放系统轻提示音'),
                  value: store.soundEnabled,
                  onChanged: (value) => store.updatePreferences(
                    soundEnabled: value,
                  ),
                ),
                SwitchListTile(
                  secondary: const Icon(QingheIcons.privacy),
                  title: const Text('隐私模式'),
                  subtitle: const Text('隐藏应用内金额文本'),
                  value: store.privacyMode,
                  onChanged: (value) => store.updatePreferences(
                    privacyMode: value,
                  ),
                ),
                SwitchListTile(
                  secondary: const Icon(QingheIcons.motion_photos_off_outlined),
                  title: const Text('减少动态效果'),
                  subtitle: const Text('为低性能设备或易晕动用户减少动画'),
                  value: store.reducedMotion,
                  onChanged: store.setReducedMotion,
                ),
                _SettingTile(
                  icon: QingheIcons.calendar,
                  title: '每周起始日',
                  subtitle: store.weekStart == 1 ? '星期一' : '星期日',
                  onTap: () => _pickWeekStart(context),
                ),
                _SettingTile(
                  icon: QingheIcons.currency,
                  title: '货币偏好',
                  subtitle: store.currency,
                  onTap: () => _pickCurrency(context),
                ),
              ],
            ),
          ),
          const SectionHeader('分类与标签概览'),
          GlassPanel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(QingheIcons.category),
                  title: const Text('分类管理'),
                  subtitle: Text(
                    '${store.categories.where((item) => item.type == EntryType.expense).length} 个支出分类 · '
                    '${store.categories.where((item) => item.type == EntryType.income).length} 个收入分类 · '
                    '${customCategories.length} 个自定义分类',
                  ),
                  trailing: const Icon(QingheIcons.next_rounded),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const CategoryManagerPage(),
                    ),
                  ),
                ),
                ListTile(
                  leading: const Icon(QingheIcons.tag),
                  title: const Text('流水标签'),
                  subtitle: Text(
                    store.allTransactionTags.isEmpty
                        ? '暂无标签'
                        : '${store.allTransactionTags.length} 个标签：${store.allTransactionTags.take(4).join('、')}',
                  ),
                  trailing: const Icon(QingheIcons.next_rounded),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const CategoryManagerPage(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SectionHeader('备份与恢复'),
          GlassPanel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _SettingTile(
                  icon: QingheIcons.upload,
                  title: '导出完整 JSON 备份',
                  subtitle: '使用系统文件选择器保存',
                  onTap: () => _export(context),
                ),
                _SettingTile(
                  icon: QingheIcons.file_download_outlined,
                  title: '从 JSON 文件恢复',
                  subtitle: '兼容旧版青荷导出结构',
                  onTap: () => _import(context),
                ),
                _SettingTile(
                  icon: QingheIcons.copy,
                  title: '复制 JSON 到剪贴板',
                  onTap: () async {
                    await Clipboard.setData(
                      ClipboardData(text: store.exportJson()),
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('备份 JSON 已复制')),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
          const SectionHeader('帮助与关于'),
          GlassPanel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _SettingTile(
                  icon: QingheIcons.info,
                  title: '关于青荷记账',
                  subtitle: '版本、技术基线、隐私说明和第三方许可',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AboutPage()),
                  ),
                ),
                _SettingTile(
                  icon: QingheIcons.thanks,
                  title: '鸣谢与开源许可',
                  subtitle: '鸣谢 https://phosphoricons.com 与 MIT License',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AcknowledgementsPage(),
                    ),
                  ),
                ),
                _SettingTile(
                  icon: QingheIcons.health,
                  title: '数据健康检查',
                  subtitle: '查看备份体积、引用完整性和记录覆盖率',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const DataHealthPage()),
                  ),
                ),
              ],
            ),
          ),
          const SectionHeader('危险操作'),
          GlassPanel(
            padding: EdgeInsets.zero,
            child: _SettingTile(
              icon: QingheIcons.delete_forever_outlined,
              title: '清空并重置数据',
              subtitle: '此操作不可撤销',
              danger: true,
              onTap: () => _reset(context),
            ),
          ),
          const SizedBox(height: 18),
          Center(
            child: Text(
              '青荷记账 Flutter 1.2.0\n本地优先 · 无账号 · 无网络权限',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }

  String _labelForThemeMode(String value) {
    return switch (value) {
      'dark' => '深色',
      'system' => '跟随系统',
      'time' => '按时间切换',
      _ => '浅色',
    };
  }

  String _labelForThemeColor(String value) {
    return switch (value) {
      'indigo' => '靛蓝',
      'violet' => '鸢尾紫',
      'amber' => '琥珀',
      'rose' => '蔷薇',
      'blue' => '海蓝',
      'cyan' => '青蓝',
      'teal' => '水鸭青',
      'lime' => '青柠',
      'orange' => '橙',
      'pink' => '粉',
      'slate' => '石板灰',
      _ => '青荷绿',
    };
  }

  Future<String?> _pickValue(
    BuildContext context, {
    required String title,
    required String current,
    required Map<String, String> options,
  }) {
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: Text(title),
        children: options.entries
            .map(
              (entry) => RadioListTile<String>(
                value: entry.key,
                groupValue: current,
                title: Text(entry.value),
                onChanged: (value) => Navigator.pop(dialogContext, value),
              ),
            )
            .toList(),
      ),
    );
  }

  Future<void> _editProfile(BuildContext context) async {
    final store = LedgerScope.read(context);
    final nameController = TextEditingController(text: store.username);
    final tagsController = TextEditingController(
      text: store.profileTags.join('，'),
    );
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('编辑本地档案'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: '昵称'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: tagsController,
              decoration: const InputDecoration(
                labelText: '标签',
                hintText: '使用逗号分隔，例如：学生，生活费',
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
            child: const Text('保存'),
          ),
        ],
      ),
    );
    final name = nameController.text;
    final tags = tagsController.text
        .split(RegExp(r'[,，;；]'))
        .map((tag) => tag.trim())
        .where((tag) => tag.isNotEmpty)
        .toList();
    nameController.dispose();
    tagsController.dispose();
    if (confirmed == true) {
      await store.updateLocalProfile(name: name, tags: tags);
    }
  }

  Future<void> _pickThemeMode(BuildContext context) async {
    final store = LedgerScope.read(context);
    final value = await _pickValue(
      context,
      title: '主题模式',
      current: store.themeMode,
      options: const {
        'light': '浅色',
        'dark': '深色',
        'system': '跟随系统',
        'time': '按时间切换',
      },
    );
    if (value != null) await store.setThemeMode(value);
  }

  Future<void> _pickThemeColor(BuildContext context) async {
    final store = LedgerScope.read(context);
    final value = await _pickValue(
      context,
      title: '主题色',
      current: store.themeColor,
      options: const {
        'emerald': '青荷绿',
        'indigo': '靛蓝',
        'violet': '鸢尾紫',
        'amber': '琥珀',
        'rose': '蔷薇',
        'blue': '海蓝',
        'cyan': '青蓝',
        'teal': '水鸭青',
        'lime': '青柠',
        'orange': '橙',
        'pink': '粉',
        'slate': '石板灰',
      },
    );
    if (value != null) await store.updatePreferences(themeColor: value);
  }

  Future<void> _pickThemeIntensity(BuildContext context) async {
    final store = LedgerScope.read(context);
    final value = await _pickValue(
      context,
      title: '视觉强度',
      current: store.themeIntensity,
      options: const {'bold': '鲜明', 'subtle': '克制'},
    );
    if (value != null) {
      await store.updatePreferences(themeIntensity: value);
    }
  }

  Future<void> _pickLayoutDensity(BuildContext context) async {
    final store = LedgerScope.read(context);
    final value = await _pickValue(
      context,
      title: '布局密度',
      current: store.layoutDensity,
      options: const {'standard': '标准', 'compact': '紧凑'},
    );
    if (value != null) await store.updatePreferences(layoutDensity: value);
  }

  Future<void> _pickWeekStart(BuildContext context) async {
    final store = LedgerScope.read(context);
    final value = await _pickValue(
      context,
      title: '每周起始日',
      current: store.weekStart.toString(),
      options: const {'1': '星期一', '0': '星期日'},
    );
    if (value != null) {
      await store.updatePreferences(weekStart: int.parse(value));
    }
  }

  Future<void> _pickCurrency(BuildContext context) async {
    final store = LedgerScope.read(context);
    final value = await _pickValue(
      context,
      title: '货币偏好',
      current: store.currency,
      options: const {
        'CNY': 'CNY 人民币',
        'USD': 'USD 美元',
        'EUR': 'EUR 欧元',
        'GBP': 'GBP 英镑',
        'JPY': 'JPY 日元',
      },
    );
    if (value != null) await store.updatePreferences(currency: value);
  }

  Future<void> _editDarkSchedule(BuildContext context) async {
    final store = LedgerScope.read(context);
    TimeOfDay parse(String raw, TimeOfDay fallback) {
      final parts = raw.split(':');
      if (parts.length != 2) return fallback;
      final hour = int.tryParse(parts[0]);
      final minute = int.tryParse(parts[1]);
      if (hour == null || minute == null) return fallback;
      return TimeOfDay(hour: hour, minute: minute);
    }

    var start = parse(store.darkStartTime, const TimeOfDay(hour: 18, minute: 0));
    var end = parse(store.darkEndTime, const TimeOfDay(hour: 6, minute: 0));
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: const Text('定时深色模式'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: const Text('开始时间'),
                trailing: Text(start.format(dialogContext)),
                onTap: () async {
                  final value = await showTimePicker(
                    context: dialogContext,
                    initialTime: start,
                  );
                  if (value != null) setDialogState(() => start = value);
                },
              ),
              ListTile(
                title: const Text('结束时间'),
                trailing: Text(end.format(dialogContext)),
                onTap: () async {
                  final value = await showTimePicker(
                    context: dialogContext,
                    initialTime: end,
                  );
                  if (value != null) setDialogState(() => end = value);
                },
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
      ),
    );
    if (confirmed != true) return;
    String encode(TimeOfDay value) =>
        '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
    await store.updatePreferences(
      darkStartTime: encode(start),
      darkEndTime: encode(end),
    );
  }

  Future<void> _export(BuildContext context) async {
    try {
      final exported = await LedgerScope.read(context).exportToFile();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(exported ? '备份已导出' : '已取消')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('导出失败：$error')),
        );
      }
    }
  }

  Future<void> _import(BuildContext context) async {
    try {
      final imported = await LedgerScope.read(context).importFromFile();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(imported ? '数据恢复完成' : '已取消')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('导入失败：$error')),
        );
      }
    }
  }

  Future<void> _reset(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('确认重置？'),
        content: const Text('所有钱包、流水、预算、模板、结算档案、目标和报告都会被删除。建议先导出备份。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('重置'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await LedgerScope.read(context).reset();
    }
  }

}

class _SettingTile extends StatelessWidget {
  const _SettingTile({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final dangerColor = danger ? Theme.of(context).colorScheme.error : null;
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: dangerColor),
      title: Text(
        title,
        style: TextStyle(color: dangerColor, fontWeight: FontWeight.w700),
      ),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: const Icon(QingheIcons.next),
    );
  }
}
