import 'package:flutter/material.dart';
import '../../core/qinghe_icons.dart';

import '../../widgets/qinghe_widgets.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  static const appVersion = String.fromEnvironment(
    'FLUTTER_BUILD_NAME',
    defaultValue: '1.6.0',
  );
  static const appBuildNumber = String.fromEnvironment(
    'FLUTTER_BUILD_NUMBER',
    defaultValue: '160',
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text(
          '关于青荷记账',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 120),
        children: [
          GlassPanel(
            radius: 30,
            child: Column(
              children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF2F9A78), Color(0xFF8ED4B9)],
                    ),
                  ),
                  child: const Icon(
                    QingheIcons.eco_rounded,
                    color: Colors.white,
                    size: 42,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  '青荷记账',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                ),
                const SizedBox(height: 4),
                const Text('Flutter 完整重写版 · $appVersion+$appBuildNumber'),
                const SizedBox(height: 12),
                const Text(
                  'Android 优先、本地优先、无账号、无云端依赖。',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SectionHeader('产品原则'),
          const GlassPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Principle(
                  icon: QingheIcons.lock_outline_rounded,
                  title: '数据留在设备',
                  detail: '账本存储在应用私有目录，导入和导出由用户主动发起。',
                ),
                _Principle(
                  icon: QingheIcons.calculate_outlined,
                  title: '口径可解释',
                  detail: '原始支出、报销扣回、净支出和现金流分别展示，不混为一谈。',
                ),
                _Principle(
                  icon: QingheIcons.auto_graph_rounded,
                  title: '分析服务于行动',
                  detail: '图表不仅展示数字，还提供周期比较、风险预测和数据质量提示。',
                ),
                _Principle(
                  icon: QingheIcons.animation_outlined,
                  title: '视觉与性能并重',
                  detail: '复杂视觉集中于关键区域，并提供减少动态效果与克制视觉模式。',
                ),
              ],
            ),
          ),
          const SectionHeader('技术基线'),
          const GlassPanel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: Icon(QingheIcons.flutter_dash_rounded),
                  title: Text('Flutter / Dart'),
                  subtitle: Text('Dart SDK >=3.3.0 <4.0.0'),
                ),
                ListTile(
                  leading: Icon(QingheIcons.android_rounded),
                  title: Text('Android'),
                  subtitle: Text('minSdk 24 · JDK 17 · Gradle 8.14'),
                ),
                ListTile(
                  leading: Icon(QingheIcons.storage_rounded),
                  title: Text('本地数据'),
                  subtitle: Text('原子 JSON 文件写入与系统文件选择器备份'),
                ),
                ListTile(
                  leading: Icon(QingheIcons.blur_on_rounded),
                  title: Text('视觉系统'),
                  subtitle: Text('Material 3、玻璃表面、自定义 Canvas 图表'),
                ),
              ],
            ),
          ),
          const SectionHeader('开源许可'),
          GlassPanel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(QingheIcons.description_outlined),
                  title: const Text('查看第三方许可'),
                  trailing: const Icon(QingheIcons.chevron_right_rounded),
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: '青荷记账',
                    applicationVersion: '$appVersion+$appBuildNumber',
                    applicationLegalese: '本地优先的个人财务记录工具',
                  ),
                ),
              ],
            ),
          ),
          const SectionHeader('隐私说明'),
          const GlassPanel(
            child: Text(
              '正式版主 Manifest 不申请网络权限。应用不会自动上传账本，也不会在后台读取外部文件。'
              '系统文件选择器只在你主动导入或导出时打开；恢复备份前会在 Dart 层校验并修复引用。',
            ),
          ),
        ],
      ),
    );
  }
}

class _Principle extends StatelessWidget {
  const _Principle({
    required this.icon,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(fontWeight: FontWeight.w900)),
                const SizedBox(height: 3),
                Text(detail),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
