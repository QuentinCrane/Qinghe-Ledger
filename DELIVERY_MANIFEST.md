# 工程交付清单

## 当前版本

`1.6.0+160`

## 必读文件

1. `README.md`
2. `FINAL_VERIFICATION_REPORT.md`
3. `SELF_CHECK_REPORT.md`
4. `FEATURE_MATRIX.md`
5. `docs/00_技术文档索引.md`
6. `docs/18_微信支付宝流水导入与对账.md`
7. `docs/19_Phosphor图标系统桌面图标与许可.md`
8. `docs/21_Phosphor内置图标迁移与验收.md`
9. `CHANGELOG.md`

## 本轮图标集成

- 使用用户提供的 Phosphor Icons 2.1 ZIP；
- 移除第三方 `phosphoricons_flutter` 依赖；
- 全部 Feature 页面统一通过 `QingheIcons` 使用图标；
- 内置 Regular 108、Bold 11、Fill 5，共 124 个字形；
- 自定义分类提供 36 个必要图标的搜索选择器；
- README 与设置页鸣谢 https://phosphoricons.com；
- 完整 ZIP、无关 PNG/SVG 未进入工程。

## 代码与文档规模

- Flutter 运行时代码：39 个 Dart 文件；
- 测试：7 个 Dart 文件；
- Dart 源码与测试：46 个文件，22,792 行；
- Android Java：3 个文件；
- 编号技术文档：22 份；
- 工程 Markdown：31 份。

## 流水导入能力

- 微信 XLSX 与支付宝 CSV/GB18030；
- 下载引导、目标钱包、分类、批次/平台/原分类/支付方式标签；
- 逐笔勾选、分类覆盖和标签追加；
- 重复识别、退款口径、批次撤销与钱包回滚；
- 导入结果进入交易、首页、日历、分析与报告。

## 构建入口

- Windows：`build_windows.bat`
- Linux/macOS：`build_android.sh`

当前沙盒无 Flutter/Dart/Android SDK，未实际生成 APK；请在能够编译 Valora 的本机环境执行构建脚本。
