import 'package:flutter/material.dart';

import '../../core/qinghe_icons.dart';
import '../../core/qinghe_motion.dart';
import '../../state/ledger_scope.dart';
import '../../widgets/qinghe_widgets.dart';

class AppIconPage extends StatelessWidget {
  const AppIconPage({super.key});

  static const _choices = <_LauncherIconChoice>[
    _LauncherIconChoice('default', '青荷', '荷花轮廓与纯色青荷背景', 'assets/launcher_icons/default.png', QingheIcons.lotus),
    _LauncherIconChoice('leaf', '新叶', '更克制的绿色叶片', 'assets/launcher_icons/leaf.png', QingheIcons.leaf),
    _LauncherIconChoice('wallet', '钱包', '强调记账与资产管理', 'assets/launcher_icons/wallet.png', QingheIcons.wallet),
    _LauncherIconChoice('chart', '趋势', '突出分析与可视化', 'assets/launcher_icons/chart.png', QingheIcons.trend),
    _LauncherIconChoice('coins', '钱币', '暖金色资产主题', 'assets/launcher_icons/coins.png', QingheIcons.coins),
    _LauncherIconChoice('receipt', '账单', '强调流水与对账', 'assets/launcher_icons/receipt.png', QingheIcons.transactions),
    _LauncherIconChoice('minimal', '极简', '深色几何符号', 'assets/launcher_icons/minimal.png', QingheIcons.add),
    _LauncherIconChoice('midnight', '午夜', '适合深色主题的月夜版本', 'assets/launcher_icons/midnight.png', QingheIcons.moon),
  ];

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: const Text('更换应用图标', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          const GlassPanel(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(QingheIcons.appIcon, size: 30),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '选择后 Android 桌面图标会立即切换。部分桌面启动器可能需要数秒刷新，或暂时保留旧图标缓存。应用内功能和数据不受影响。',
                  ),
                ),
              ],
            ),
          ),
          const SectionHeader('图标方案'),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: .83,
            ),
            itemCount: _choices.length,
            itemBuilder: (context, index) {
              final choice = _choices[index];
              final selected = store.launcherIconId == choice.id;
              return InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: selected
                    ? null
                    : () async {
                        try {
                          await store.setLauncherIcon(choice.id);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('已切换为“${choice.title}”图标')),
                            );
                          }
                        } catch (error) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('图标切换失败：$error')),
                            );
                          }
                        }
                      },
                child: AnimatedContainer(
                  duration: QingheMotion.resolve(context, QingheMotion.section),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: selected
                        ? Theme.of(context).colorScheme.primaryContainer.withValues(alpha: .55)
                        : Theme.of(context).colorScheme.surface.withValues(alpha: .55),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: selected
                          ? Theme.of(context).colorScheme.primary
                          : Theme.of(context).dividerColor.withValues(alpha: .35),
                      width: selected ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    children: [
                      Expanded(
                        child: Center(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(28),
                            child: Image.asset(choice.asset, width: 96, height: 96),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Icon(choice.previewIcon, size: 18),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(choice.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                          ),
                          if (selected) const Icon(QingheIcons.check, size: 19),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(choice.subtitle, style: Theme.of(context).textTheme.bodySmall),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _LauncherIconChoice {
  const _LauncherIconChoice(this.id, this.title, this.subtitle, this.asset, this.previewIcon);
  final String id;
  final String title;
  final String subtitle;
  final String asset;
  final IconData previewIcon;
}
