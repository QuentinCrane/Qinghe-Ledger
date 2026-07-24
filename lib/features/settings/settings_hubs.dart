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

class FinanceDataSettingsPage extends StatelessWidget {
  const FinanceDataSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    return _SettingsScaffold(
      title: '账本与数据',
      children: [
        _SettingsGroup(
          children: [
            _HubTile(
              icon: QingheIcons.wallet,
              title: '钱包管理',
              subtitle: '${store.wallets.length} 个钱包',
              page: const WalletsPage(),
            ),
            _HubTile(
              icon: QingheIcons.transactions,
              title: '导入微信 / 支付宝流水',
              subtitle: '分步导入、时间筛选、分页预览',
              page: const StatementImportPage(),
            ),
            _HubTile(
              icon: QingheIcons.category,
              title: '分类与标签',
              subtitle: '分类图标、标签和引用管理',
              page: const CategoryManagerPage(),
            ),
            ListTile(
              leading: const Icon(QingheIcons.restart_alt_rounded),
              title: const Text('手动刷新账本'),
              subtitle: const Text('从本地存储重新读取并更新页面'),
              trailing: const Icon(QingheIcons.next),
              onTap: () => _refreshLedger(context),
            ),
            ListTile(
              leading: const Icon(QingheIcons.database),
              title: const Text('重新计算派生数据'),
              subtitle: const Text('修复引用并刷新预算、报销与统计口径'),
              trailing: const InfoIconButton(
                title: '何时使用？',
                message: '当导入、恢复或编辑后页面数据没有立即更新时，可以先手动刷新；若预算、分类或报销统计仍不一致，再执行重新计算派生数据。该操作不会删除流水。',
              ),
              onTap: () => _rebuildDerived(context),
            ),
          ],
        ),
        const SectionHeader('规划与归档'),
        const _SettingsGroup(
          children: [
            _HubTile(
              icon: QingheIcons.target,
              title: '存钱目标',
              page: GoalsPage(),
            ),
            _HubTile(
              icon: QingheIcons.template,
              title: '预算模板',
              page: BudgetTemplatesPage(),
            ),
            _HubTile(
              icon: QingheIcons.archive,
              title: '预算结算档案',
              page: BudgetSettlementsPage(),
            ),
            _HubTile(
              icon: QingheIcons.report,
              title: '报告中心',
              page: ReportsPage(),
            ),
          ],
        ),
      ],
    );
  }

  static Future<void> _refreshLedger(BuildContext context) async {
    final store = LedgerScope.read(context);
    final ok = await store.refreshFromDisk();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ok ? '账本已从本地存储重新载入' : '没有可重新载入的数据')),
    );
  }

  static Future<void> _rebuildDerived(BuildContext context) async {
    final store = LedgerScope.read(context);
    await store.rebuildDerivedData();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('预算、报销和统计派生数据已重新计算')),
    );
  }
}

class AppearanceSettingsPage extends StatelessWidget {
  const AppearanceSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    return _SettingsScaffold(
      title: '外观与交互',
      children: [
        _SettingsGroup(
          children: [
            _HubTile(
              icon: QingheIcons.appIcon,
              title: '应用图标',
              subtitle: '切换 Android 桌面图标',
              page: const AppIconPage(),
            ),
            ListTile(
              leading: const Icon(QingheIcons.moon),
              title: const Text('主题模式'),
              subtitle: Text(_themeLabel(store.themeMode)),
              trailing: const Icon(QingheIcons.next),
              onTap: () => _pickThemeMode(context),
            ),
            ListTile(
              leading: const Icon(QingheIcons.palette),
              title: const Text('主题色'),
              subtitle: Text(_colorLabel(store.themeColor)),
              trailing: const Icon(QingheIcons.next),
              onTap: () => _pickThemeColor(context),
            ),
            const ListTile(
              leading: Icon(QingheIcons.layers),
              title: Text('界面材质'),
              subtitle: Text('纯色层级 · 无装饰性渐变'),
              trailing: InfoIconButton(
                title: '纯色层级设计',
                message: '页面背景、资产卡和分析主卡使用暖白/深灰纯色层级、细边框和少量阴影。主题色只用于数据、状态和交互强调，不再铺设大面积渐变。',
              ),
            ),
            SwitchListTile(
              secondary: const Icon(QingheIcons.animation),
              title: const Text('减少动态效果'),
              subtitle: const Text('关闭大幅动画，降低低性能设备负担'),
              value: store.reducedMotion,
              onChanged: store.setReducedMotion,
            ),
            SwitchListTile(
              secondary: const Icon(QingheIcons.sound),
              title: const Text('声音反馈'),
              value: store.soundEnabled,
              onChanged: (value) => store.updatePreferences(soundEnabled: value),
            ),
            SwitchListTile(
              secondary: const Icon(QingheIcons.privacy),
              title: const Text('隐私金额模式'),
              subtitle: const Text('隐藏页面中的金额内容'),
              value: store.privacyMode,
              onChanged: (value) => store.updatePreferences(privacyMode: value),
            ),
          ],
        ),
        const SectionHeader('密度与排版'),
        _SettingsGroup(
          children: [
            ListTile(
              leading: const Icon(QingheIcons.density),
              title: const Text('页面密度'),
              subtitle: Text(store.layoutDensity == 'compact' ? '紧凑' : '标准'),
              trailing: const Icon(QingheIcons.next),
              onTap: () => _pickDensity(context),
            ),
            const ListTile(
              leading: Icon(QingheIcons.text),
              title: Text('字体与显示缩放'),
              trailing: InfoIconButton(
                title: '字体与显示缩放',
                message: '青荷已经缩小标题和正文的默认字号，但仍尊重 Android 系统字体缩放。若页面文字过大，可同时检查系统“字体大小”和“显示大小”。',
              ),
            ),
          ],
        ),
      ],
    );
  }

  static Future<void> _pickThemeMode(BuildContext context) async {
    final store = LedgerScope.read(context);
    final result = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(title: Text('主题模式')),
            for (final item in const {
              'light': '浅色',
              'dark': '深色',
              'system': '跟随系统',
              'time': '按时间切换',
            }.entries)
              RadioListTile<String>(
                value: item.key,
                groupValue: store.themeMode,
                title: Text(item.value),
                onChanged: (value) => Navigator.pop(sheetContext, value),
              ),
          ],
        ),
      ),
    );
    if (result != null) await store.setThemeMode(result);
  }

  static Future<void> _pickThemeColor(BuildContext context) async {
    final store = LedgerScope.read(context);
    const colors = {
      'emerald': '青荷绿',
      'blue': '湖蓝',
      'violet': '紫罗兰',
      'amber': '琥珀',
      'rose': '玫瑰',
      'slate': '岩灰',
    };
    final result = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(title: Text('主题色')),
            for (final item in colors.entries)
              RadioListTile<String>(
                value: item.key,
                groupValue: store.themeColor,
                title: Text(item.value),
                onChanged: (value) => Navigator.pop(sheetContext, value),
              ),
          ],
        ),
      ),
    );
    if (result != null) await store.updatePreferences(themeColor: result);
  }

  static Future<void> _pickDensity(BuildContext context) async {
    final store = LedgerScope.read(context);
    final result = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(title: Text('页面密度')),
            for (final item in const {'standard': '标准', 'compact': '紧凑'}.entries)
              RadioListTile<String>(
                value: item.key,
                groupValue: store.layoutDensity,
                title: Text(item.value),
                onChanged: (value) => Navigator.pop(sheetContext, value),
              ),
          ],
        ),
      ),
    );
    if (result != null) await store.updatePreferences(layoutDensity: result);
  }

  static String _themeLabel(String value) => switch (value) {
        'dark' => '深色',
        'system' => '跟随系统',
        'time' => '按时间切换',
        _ => '浅色',
      };

  static String _colorLabel(String value) => switch (value) {
        'blue' => '湖蓝',
        'violet' => '紫罗兰',
        'amber' => '琥珀',
        'rose' => '玫瑰',
        'slate' => '岩灰',
        _ => '青荷绿',
      };
}

class AnalysisReportSettingsPage extends StatelessWidget {
  const AnalysisReportSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const _SettingsScaffold(
      title: '分析与报告',
      children: [
        _SettingsGroup(
          children: [
            _HubTile(
              icon: QingheIcons.preferences,
              title: '记账与分析偏好',
              subtitle: '默认钱包、统计范围和金额口径',
              page: PreferencesPage(),
            ),
            _HubTile(
              icon: QingheIcons.report,
              title: '报告中心',
              subtitle: '创建、对比和导出报告',
              page: ReportsPage(),
            ),
          ],
        ),
      ],
    );
  }
}

class BackupMaintenanceSettingsPage extends StatelessWidget {
  const BackupMaintenanceSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    return _SettingsScaffold(
      title: '备份与维护',
      children: [
        const CompactSectionTitle(
          title: '备份与恢复',
          infoTitle: '为什么使用 .qinghe？',
          infoMessage: '.qinghe 是青荷的专属备份扩展名，内部仍是带 schemaVersion 的版本化 JSON。它兼顾可迁移、可校验和故障恢复，也能减少被普通文本应用误改的风险；旧版 JSON 仍可导入。',
        ),
        const SizedBox(height: 8),
        _SettingsGroup(
          children: [
            ListTile(
              leading: const Icon(QingheIcons.download),
              title: const Text('导出 .qinghe 完整备份'),
              subtitle: const Text('包含钱包、流水、预算、报告和设置'),
              trailing: const Icon(QingheIcons.next),
              onTap: store.exportToFile,
            ),
            ListTile(
              leading: const Icon(QingheIcons.upload),
              title: const Text('从 .qinghe / JSON 恢复'),
              subtitle: const Text('兼容旧版 JSON 备份'),
              trailing: const Icon(QingheIcons.next),
              onTap: () async {
                final ok = await store.importFromFile();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(ok ? '恢复完成' : '未选择文件')),
                );
              },
            ),
            ListTile(
              leading: const Icon(QingheIcons.copy),
              title: const Text('复制备份 JSON'),
              subtitle: const Text('用于人工排查，不建议作为日常备份方式'),
              onTap: () async {
                await Clipboard.setData(ClipboardData(text: store.exportJson()));
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('备份内容已复制')),
                );
              },
            ),
            const _HubTile(
              icon: QingheIcons.health,
              title: '数据健康与维护',
              subtitle: '一致性检查、引用修复和重复流水清理',
              page: DataHealthPage(),
            ),
          ],
        ),
      ],
    );
  }
}

class AboutSettingsHubPage extends StatelessWidget {
  const AboutSettingsHubPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const _SettingsScaffold(
      title: '关于与许可',
      children: [
        _SettingsGroup(
          children: [
            _HubTile(
              icon: QingheIcons.info,
              title: '关于青荷记账',
              page: AboutPage(),
            ),
            _HubTile(
              icon: QingheIcons.thanks,
              title: '鸣谢与开源许可',
              subtitle: '包含 Phosphor Icons 等第三方声明',
              page: AcknowledgementsPage(),
            ),
          ],
        ),
      ],
    );
  }
}

class _SettingsScaffold extends StatelessWidget {
  const _SettingsScaffold({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: Text(title),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: children,
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      padding: EdgeInsets.zero,
      child: Column(children: children),
    );
  }
}

class _HubTile extends StatelessWidget {
  const _HubTile({
    required this.icon,
    required this.title,
    required this.page,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget page;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: const Icon(QingheIcons.next),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => page),
      ),
    );
  }
}
