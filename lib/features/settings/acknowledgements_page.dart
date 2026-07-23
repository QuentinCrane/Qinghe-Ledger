import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/qinghe_icons.dart';
import '../../widgets/qinghe_widgets.dart';

class AcknowledgementsPage extends StatelessWidget {
  const AcknowledgementsPage({super.key});


  static const _coreLicense = '''MIT License

Copyright (c) 2020-2024 Phosphor Icons

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.''';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: const Text(
          '鸣谢与开源许可',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          GlassPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Icon(QingheIcons.thanks, size: 30),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Phosphor Icons',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text('灵活、清晰的开源界面图标体系'),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  '青荷记账的导航、分析、报告、设置、流水导入与分类图标采用 Phosphor 的视觉语言。感谢 Phosphor Icons 团队对开源设计生态的贡献。',
                ),
                const SizedBox(height: 10),
                SelectableText(
                  'https://phosphoricons.com',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(
                      const ClipboardData(text: 'https://phosphoricons.com'),
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Phosphor Icons 官网地址已复制')),
                      );
                    }
                  },
                  icon: const Icon(QingheIcons.copy),
                  label: const Text('复制官网地址'),
                ),
              ],
            ),
          ),
          const SectionHeader('使用与归属说明'),
          const GlassPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _NoticeRow(
                  icon: QingheIcons.layers,
                  text: '图标直接从用户提供的 Phosphor Icons 2.1 字体归档裁剪并内置。',
                ),
                SizedBox(height: 10),
                _NoticeRow(
                  icon: QingheIcons.shield,
                  text: 'Phosphor 图标字体使用 MIT License；应用保留上游版权声明和完整许可文本。',
                ),
                SizedBox(height: 10),
                _NoticeRow(
                  icon: QingheIcons.info,
                  text: '应用不依赖第三方 Flutter 图标包，仅内置实际使用的 Regular、Bold、Fill 字形。',
                ),
                SizedBox(height: 10),
                _NoticeRow(
                  icon: QingheIcons.appIcon,
                  text: '可切换的 Android 桌面图标为青荷记账原创图形，不复制支付平台或 Phosphor 品牌标志。',
                ),
              ],
            ),
          ),
          const SectionHeader('内置图标子集'),
          const GlassPanel(
            child: Text(
              '应用仅内置实际使用的 Regular、Bold、Fill 字形。完整子集清单位于 assets/fonts/ICON_SUBSET_MANIFEST.json，不包含无关的完整图标库。',
            ),
          ),
          const SectionHeader('Phosphor Icons MIT License'),
          _LicensePanel(
            title: '上游图标与字体 · Copyright (c) 2020-2024 Phosphor Icons',
            license: _coreLicense,
          ),
          const SectionHeader('项目内许可文件'),
          const GlassPanel(
            child: Text(
              '完整声明保存在 THIRD_PARTY_NOTICES.md、assets/fonts/ICON_SUBSET_MANIFEST.json 与 licenses/PHOSPHOR_ICONS_LICENSE.txt。发布源代码、APK 或包含相关字体/图标的实质性副本时，请保留这些声明。',
            ),
          ),
        ],
      ),
    );
  }
}

class _LicensePanel extends StatelessWidget {
  const _LicensePanel({required this.title, required this.license});

  final String title;
  final String license;

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            childrenPadding: EdgeInsets.zero,
            leading: const Icon(QingheIcons.shield),
            title: const Text('查看完整 MIT License'),
            children: [
              SelectableText(
                license,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.45),
              ),
            ],
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: license));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('许可文本已复制')),
                );
              }
            },
            icon: const Icon(QingheIcons.copy),
            label: const Text('复制许可文本'),
          ),
        ],
      ),
    );
  }
}

class _NoticeRow extends StatelessWidget {
  const _NoticeRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      );
}
