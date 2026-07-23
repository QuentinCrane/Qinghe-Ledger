import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/qinghe_icons.dart';
import '../../state/ledger_scope.dart';
import '../../state/ledger_store.dart';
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

enum _SettingsGroup { finance, appearance, backup, help }

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);

    void openGroup(_SettingsGroup group) {
      Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => _SettingsGroupPage(group: group, owner: this),
        ),
      );
    }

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
          const SectionHeader('设置分类'),
          GlassPanel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _SettingTile(
                  icon: QingheIcons.wallet,
                  title: '账本与数据',
                  subtitle: '钱包、平台流水导入、预算、目标、报告与分类',
                  onTap: () => openGroup(_SettingsGroup.finance),
                ),
                _SettingTile(
                  icon: QingheIcons.palette,
                  title: '外观与交互',
                  subtitle: '主题、图标、布局密度、声音、隐私与动画',
                  onTap: () => openGroup(_SettingsGroup.appearance),
                ),
                _SettingTile(
                  icon: QingheIcons.archive,
                  title: '备份与恢复',
                  subtitle: '压缩 QHB 备份、旧 JSON 恢复与可读副本',
                  onTap: () => openGroup(_SettingsGroup.backup),
                ),
                _SettingTile(
                  icon: QingheIcons.info,
                  title: '帮助与维护',
                  subtitle: '关于、开源许可、数据检查与重置',
                  onTap: () => openGroup(_SettingsGroup.help),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Center(
            child: Text(
              '青荷记账 Flutter 1.6.0\n本地优先 · 无账号 · 无网络权限',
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

class _SettingsGroupPage extends StatelessWidget {
  const _SettingsGroupPage({
    required this.group,
    required this.owner,
  });

  final _SettingsGroup group;
  final SettingsPage owner;

  String get title => switch (group) {
        _SettingsGroup.finance => '账本与数据',
        _SettingsGroup.appearance => '外观与交互',
        _SettingsGroup.backup => '备份与恢复',
        _SettingsGroup.help => '帮助与维护',
      };

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
        children: switch (group) {
          _SettingsGroup.finance => _finance(context, store),
          _SettingsGroup.appearance => _appearance(context, store),
          _SettingsGroup.backup => _backup(context, store),
          _SettingsGroup.help => _help(context),
        },
      ),
    );
  }

  List<Widget> _finance(BuildContext context, LedgerStore store) {
    final customCategories = store.categories.where((item) => item.isCustom).length;
    return [
      const SectionHeader('日常账本'),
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
              subtitle: '分页预览、日期范围、标签与分类校对',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const StatementImportPage()),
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
              subtitle: '${store.categories.length} 个分类 · $customCategories 个自定义分类',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CategoryManagerPage()),
              ),
            ),
          ],
        ),
      ),
      const SectionHeader('预算、目标与报告'),
      GlassPanel(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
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
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const BudgetTemplatesPage()),
              ),
            ),
            _SettingTile(
              icon: QingheIcons.archive,
              title: '预算结算档案',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const BudgetSettlementsPage()),
              ),
            ),
            _SettingTile(
              icon: QingheIcons.report,
              title: '报告中心',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ReportsPage()),
              ),
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _appearance(BuildContext context, LedgerStore store) => [
        const SectionHeader('显示'),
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
                subtitle: owner._labelForThemeMode(store.themeMode),
                onTap: () => owner._pickThemeMode(context),
              ),
              if (store.themeMode == 'time')
                _SettingTile(
                  icon: QingheIcons.calendar,
                  title: '定时深色模式',
                  subtitle: '${store.darkStartTime}—${store.darkEndTime}',
                  onTap: () => owner._editDarkSchedule(context),
                ),
              _SettingTile(
                icon: QingheIcons.palette,
                title: '主题色',
                subtitle: owner._labelForThemeColor(store.themeColor),
                onTap: () => owner._pickThemeColor(context),
              ),
              _SettingTile(
                icon: QingheIcons.layers,
                title: '视觉强度',
                subtitle: store.themeIntensity == 'subtle' ? '克制' : '鲜明',
                onTap: () => owner._pickThemeIntensity(context),
              ),
              _SettingTile(
                icon: QingheIcons.density,
                title: '布局密度',
                subtitle: store.layoutDensity == 'compact' ? '紧凑' : '标准',
                onTap: () => owner._pickLayoutDensity(context),
              ),
            ],
          ),
        ),
        const SectionHeader('交互与隐私'),
        GlassPanel(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              SwitchListTile(
                secondary: const Icon(QingheIcons.sound),
                title: const Text('操作提示音'),
                subtitle: const Text('新增流水时播放系统轻提示音'),
                value: store.soundEnabled,
                onChanged: (value) => store.updatePreferences(soundEnabled: value),
              ),
              SwitchListTile(
                secondary: const Icon(QingheIcons.privacy),
                title: const Text('隐私模式'),
                subtitle: const Text('隐藏应用内金额文本'),
                value: store.privacyMode,
                onChanged: (value) => store.updatePreferences(privacyMode: value),
              ),
              SwitchListTile(
                secondary: const Icon(QingheIcons.motion_photos_off_outlined),
                title: const Text('减少动态效果'),
                subtitle: const Text('降低动画与绘制负担，适合低性能设备'),
                value: store.reducedMotion,
                onChanged: store.setReducedMotion,
              ),
              _SettingTile(
                icon: QingheIcons.calendar,
                title: '每周起始日',
                subtitle: store.weekStart == 1 ? '星期一' : '星期日',
                onTap: () => owner._pickWeekStart(context),
              ),
              _SettingTile(
                icon: QingheIcons.currency,
                title: '货币偏好',
                subtitle: store.currency,
                onTap: () => owner._pickCurrency(context),
              ),
            ],
          ),
        ),
      ];

  List<Widget> _backup(BuildContext context, LedgerStore store) => [
        GlassPanel(
          child: Text(
            '正式备份使用 .qhb：内部仍是带版本号的 JSON，但经过 GZIP 压缩，体积更小。恢复时同时兼容 .qhb 和旧版 .json。',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
        const SectionHeader('备份操作'),
        GlassPanel(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _SettingTile(
                icon: QingheIcons.upload,
                title: '导出青荷备份（QHB）',
                subtitle: '推荐用于迁移与长期保存',
                onTap: () => owner._export(context),
              ),
              _SettingTile(
                icon: QingheIcons.file_download_outlined,
                title: '恢复备份文件',
                subtitle: '支持 .qhb 与旧版 .json',
                onTap: () => owner._import(context),
              ),
              _SettingTile(
                icon: QingheIcons.copy,
                title: '复制可读 JSON',
                subtitle: '用于人工检查或开发调试',
                onTap: () async {
                  await Clipboard.setData(ClipboardData(text: store.exportJson()));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('可读 JSON 已复制')),
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ];

  List<Widget> _help(BuildContext context) => [
        const SectionHeader('帮助与信息'),
        GlassPanel(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              _SettingTile(
                icon: QingheIcons.info,
                title: '关于青荷记账',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AboutPage()),
                ),
              ),
              _SettingTile(
                icon: QingheIcons.thanks,
                title: '鸣谢与开源许可',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AcknowledgementsPage()),
                ),
              ),
              _SettingTile(
                icon: QingheIcons.health,
                title: '数据健康与维护',
                subtitle: '检查引用、重复记录与备份体积',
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
            subtitle: '此操作不可撤销，请先备份',
            danger: true,
            onTap: () => owner._reset(context),
          ),
        ),
      ];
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
