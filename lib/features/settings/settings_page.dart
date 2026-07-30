import 'package:flutter/material.dart';

import '../../core/qinghe_icons.dart';
import '../../core/qinghe_motion.dart';
import '../../state/ledger_scope.dart';
import '../wallets/wallets_page.dart';
import 'accounting_period_settings_page.dart';
import 'category_manager_page.dart';
import 'data_health_page.dart';
import 'preferences_page.dart';
import 'settings_hubs.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage>
    with SingleTickerProviderStateMixin {
  static const _searchItems = <String>[
    '钱包管理',
    '账户与安全',
    '数据备份与恢复',
    '导入与导出',
    '多设备迁移',
    '记账偏好',
    '账期与季度',
    '分类管理',
    '标签管理',
    '预算设置',
    '分析与报告偏好',
    '数据健康检查',
    '主题模式',
    '通用设置',
    '关于青荷',
  ];

  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  late final AnimationController _searchAnimationController;
  late final Animation<double> _searchAnimation;
  bool _searchExpanded = false;

  @override
  void initState() {
    super.initState();
    _searchAnimationController = AnimationController(
      vsync: this,
      duration: QingheMotion.page,
      reverseDuration: QingheMotion.section,
    );
    _searchAnimation = CurvedAnimation(
      parent: _searchAnimationController,
      curve: QingheMotion.enter,
      reverseCurve: QingheMotion.exit,
    );
  }

  @override
  void dispose() {
    _searchAnimationController.dispose();
    _searchFocusNode.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final query = _searchController.text.trim().toLowerCase();
    final results = _searchItems
        .where(
          (item) => query.isEmpty || item.toLowerCase().contains(query),
        )
        .toList(growable: false);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        titleSpacing: 16,
        title: AnimatedBuilder(
          animation: _searchAnimation,
          builder: (context, _) {
            final progress = _searchAnimation.value;
            return Stack(
              alignment: Alignment.centerLeft,
              children: [
                IgnorePointer(
                  ignoring: progress > .01,
                  child: Opacity(
                    opacity: 1 - progress,
                    child: Transform.translate(
                      offset: Offset(-10 * progress, 0),
                      child: const Text(
                        '设置',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
                ClipRect(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    widthFactor: progress,
                    child: Opacity(
                      opacity: progress,
                      child: Transform.translate(
                        offset: Offset(18 * (1 - progress), 0),
                        child: SizedBox(
                          width: MediaQuery.sizeOf(context).width - 92,
                          child: TextField(
                            focusNode: _searchFocusNode,
                            controller: _searchController,
                            onChanged: (_) => setState(() {}),
                            textInputAction: TextInputAction.search,
                            decoration: InputDecoration(
                              hintText: '搜索设置',
                              isDense: true,
                              filled: true,
                              prefixIcon:
                                  const Icon(QingheIcons.search, size: 19),
                              suffixIcon: _searchController.text.isEmpty
                                  ? null
                                  : IconButton(
                                      tooltip: '清空',
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() {});
                                      },
                                      icon: const Icon(
                                        QingheIcons.close,
                                        size: 18,
                                      ),
                                    ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 10,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
        actions: [
          IconButton(
            tooltip: _searchExpanded ? '收起搜索' : '搜索设置',
            onPressed: _searchExpanded ? _closeSearch : _openSearch,
            icon: Icon(
              _searchExpanded ? QingheIcons.close : QingheIcons.search,
            ),
          ),
        ],
      ),
      body: QingheSectionSwitcher(
        appReducedMotion: store.reducedMotion,
        child: KeyedSubtree(
          key: ValueKey(_searchExpanded ? 'settingsSearch' : 'settingsHome'),
          child: _searchExpanded
              ? _buildSearchResults(context, results)
              : _buildSettingsList(context, store),
        ),
      ),
    );
  }

  Widget _buildSettingsList(BuildContext context, dynamic store) {
    return ListView(
      key: const PageStorageKey('settingsHomeList'),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 104),
      children: [
        _LedgerIdentityCard(
          title: store.username.trim().isEmpty ? '青荷记账' : store.username,
          subtitle: '专注记录每一笔，掌控生活节奏',
          onTap: () => _editProfile(context),
        ),
        const SizedBox(height: 12),
        const _SettingsSectionLabel('账户与数据'),
        _SettingsGroup(
          children: [
            _SettingsRow(
              icon: QingheIcons.wallet,
              title: '钱包管理',
              value: '${store.wallets.length}个',
              onTap: () => _push(context, const WalletsPage()),
            ),
            _SettingsRow(
              icon: QingheIcons.lock,
              title: '账户与安全',
              onTap: () =>
                  _push(context, const AccountSecuritySettingsPage()),
            ),
            _SettingsRow(
              icon: QingheIcons.database,
              title: '数据备份与恢复',
              onTap: () =>
                  _push(context, const BackupMaintenanceSettingsPage()),
            ),
            _SettingsRow(
              icon: QingheIcons.upload,
              title: '导入与导出',
              onTap: () =>
                  _push(context, const ImportExportSettingsPage()),
            ),
            _SettingsRow(
              icon: QingheIcons.pickerDevices,
              title: '多设备迁移',
              value: '手动备份',
              onTap: () =>
                  _push(context, const DeviceSyncSettingsPage()),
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
              icon: QingheIcons.date_range_outlined,
              title: '账期与季度',
              value: store.useCustomAccountingCalendar
                  ? '每月${store.accountingCycleStartDay}日'
                  : '自然周期',
              onTap: () =>
                  _push(context, const AccountingPeriodSettingsPage()),
            ),
            _SettingsRow(
              icon: QingheIcons.category_outlined,
              title: '分类管理',
              onTap: () => _push(context, const CategoryManagerPage()),
            ),
            _SettingsRow(
              icon: QingheIcons.tag,
              title: '标签管理',
              onTap: () => _push(
                context,
                const CategoryManagerPage(focusTags: true),
              ),
            ),
            _SettingsRow(
              icon: QingheIcons.calculator,
              title: '预算设置',
              onTap: () => LedgerScope.read(context).setTab(2),
            ),
          ],
        ),
        const _SettingsSectionLabel('分析与报告'),
        _SettingsGroup(
          children: [
            _SettingsRow(
              icon: QingheIcons.analytics,
              title: '分析与报告偏好',
              value: '${store.analyticsRangeDays}天',
              onTap: () =>
                  _push(context, const AnalysisReportSettingsPage()),
            ),
            _SettingsRow(
              icon: QingheIcons.health,
              title: '数据健康检查',
              onTap: () => _push(context, const DataHealthPage()),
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
              onTap: () => _push(context, const GeneralSettingsPage()),
            ),
            _SettingsRow(
              icon: QingheIcons.info,
              title: '关于青荷',
              onTap: () => _push(context, const AboutSettingsHubPage()),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSearchResults(BuildContext context, List<String> results) {
    final scheme = Theme.of(context).colorScheme;
    if (results.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text('没有匹配的设置项'),
        ),
      );
    }
    return ListView.separated(
      key: const PageStorageKey('settingsSearchList'),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 104),
      itemCount: results.length,
      separatorBuilder: (_, __) => const SizedBox(height: 6),
      itemBuilder: (context, index) {
        final item = results[index];
        return Material(
          color: scheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(14),
          child: ListTile(
            minTileHeight: 54,
            leading: Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: .08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(_iconFor(item), size: 17, color: scheme.primary),
            ),
            title: Text(
              item,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            trailing: const Icon(QingheIcons.chevron_right, size: 17),
            onTap: () => _openResult(context, item),
          ),
        );
      },
    );
  }

  void _openSearch() {
    final store = LedgerScope.read(context);
    final disabled = QingheMotion.disabled(
      context,
      appReducedMotion: store.reducedMotion,
    );
    _searchAnimationController.duration =
        disabled ? Duration.zero : QingheMotion.page;
    setState(() => _searchExpanded = true);
    _searchAnimationController.forward(from: 0);
    Future<void>.delayed(
      disabled ? Duration.zero : QingheMotion.small,
      () {
        if (mounted && _searchExpanded) _searchFocusNode.requestFocus();
      },
    );
  }

  Future<void> _closeSearch() async {
    final store = LedgerScope.read(context);
    final disabled = QingheMotion.disabled(
      context,
      appReducedMotion: store.reducedMotion,
    );
    _searchFocusNode.unfocus();
    if (!disabled) {
      await Future<void>.delayed(const Duration(milliseconds: 55));
    }
    _searchAnimationController.reverseDuration =
        disabled ? Duration.zero : QingheMotion.section;
    await _searchAnimationController.reverse();
    if (!mounted) return;
    _searchController.clear();
    setState(() => _searchExpanded = false);
  }

  Future<void> _openResult(BuildContext context, String item) async {
    if (item == '预算设置') {
      await _closeSearch();
      if (mounted) LedgerScope.read(context).setTab(2);
      return;
    }
    final page = switch (item) {
      '钱包管理' => const WalletsPage(),
      '账户与安全' => const AccountSecuritySettingsPage(),
      '数据备份与恢复' => const BackupMaintenanceSettingsPage(),
      '导入与导出' => const ImportExportSettingsPage(),
      '多设备迁移' => const DeviceSyncSettingsPage(),
      '记账偏好' => const PreferencesPage(),
      '账期与季度' => const AccountingPeriodSettingsPage(),
      '分类管理' => const CategoryManagerPage(),
      '标签管理' => const CategoryManagerPage(focusTags: true),
      '分析与报告偏好' => const AnalysisReportSettingsPage(),
      '数据健康检查' => const DataHealthPage(),
      '主题模式' => const AppearanceSettingsPage(),
      '通用设置' => const GeneralSettingsPage(),
      '关于青荷' => const AboutSettingsHubPage(),
      _ => null,
    };
    if (page != null) {
      await _closeSearch();
      if (mounted) {
        Navigator.push(context, QinghePageRoute(builder: (_) => page));
      }
    }
  }

  IconData _iconFor(String item) => switch (item) {
        '钱包管理' => QingheIcons.wallet,
        '账户与安全' => QingheIcons.lock,
        '数据备份与恢复' => QingheIcons.database,
        '导入与导出' => QingheIcons.upload,
        '多设备迁移' => QingheIcons.pickerDevices,
        '记账偏好' => QingheIcons.preferences,
        '账期与季度' => QingheIcons.date_range_outlined,
        '分类管理' => QingheIcons.category_outlined,
        '标签管理' => QingheIcons.tag,
        '预算设置' => QingheIcons.calculator,
        '分析与报告偏好' => QingheIcons.analytics,
        '数据健康检查' => QingheIcons.health,
        '主题模式' => QingheIcons.palette,
        '通用设置' => QingheIcons.settings,
        _ => QingheIcons.info,
      };

  void _push(BuildContext context, Widget page) {
    Navigator.push(context, QinghePageRoute(builder: (_) => page));
  }

  Future<void> _editProfile(BuildContext context) async {
    final store = LedgerScope.read(context);
    final nameController = TextEditingController(text: store.username);
    final tagController =
        TextEditingController(text: store.profileTags.join('、'));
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
                    fontWeight: FontWeight.w700,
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
                      style: const TextStyle(fontWeight: FontWeight.w700),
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
        padding: const EdgeInsets.fromLTRB(4, 2, 4, 6),
        child: Text(
          title,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
                fontSize: 12.0,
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
      margin: const EdgeInsets.only(bottom: 12),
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
                  indent: 56,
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
      minTileHeight: 54,
      minVerticalPadding: 8,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12),
      leading: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: scheme.primary.withValues(alpha: .08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 17, color: scheme.primary),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 14.2,
        ),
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
