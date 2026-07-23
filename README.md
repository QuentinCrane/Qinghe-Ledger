# 青荷记账 Flutter 重写版

这是对 `QuentinCrane/Qinghe-Ledger` 的 Android 优先、离线优先 Flutter 全量重写。工程不依赖 Supabase，不需要账号系统，不申请网络权限，核心数据保存在 Android 应用私有目录，并支持压缩 `.qhb` 全量备份，同时兼容旧版 JSON 导入。

## 微信 / 支付宝流水导入

应用支持直接导入真实个人对账文件，并将其转换为青荷流水，随后自动进入交易列表、预算口径、分析工作台和报告中心。

- 微信：`服务 → 钱包 → 账单 → 更多（三个点） → 下载账单 → 用于个人对账`，当前官方导出通常为 `.xlsx`。
- 支付宝：`我的 → 账单 → 更多（三个点） → 开具交易流水证明 → 用于个人对账`，当前官方导出通常为 GB18030 编码 `.csv`。
- 导入前可选择目标钱包、批次标签、平台标签、原始分类标签、支付方式标签、默认分类、自动分类、是否导入不计收支、是否影响钱包余额、重复交易策略和批次备注。
- 每笔流水可在预览中单独取消、改分类或增加标签；完成后可按批次一键撤销。
- 退款、中性流水、失败/关闭交易和 0 元记录会按独立规则处理，详细口径见 `docs/18_微信支付宝流水导入与对账.md`。

> 对账文件可能包含真实姓名、账号、商户和订单号。解析全程在本机完成，项目交付包不包含任何用户样例账单。

## 已实现功能

- 首页总资产、本月收支、预算进度和最近流水；
- 快速记录收入与支出；
- 流水搜索、筛选、编辑和删除；
- 多钱包管理以及交易余额联动；
- 月度/自定义周期预算、预算小项编辑、预算占用、模板、正式结算、归档和恢复；
- 待报销、部分报销、全部报销以及预算净消耗；
- 日历式流水查看；
- 储蓄目标管理；
- 多周期趋势、分类结构、现金流、预算预测、消费热力图、钱包流向和自动洞察；
- 高级分析工作台：自定义日期、钱包/分类/标签筛选、星期与时段分布、周期性消费、异常大额、报销账龄、数据质量；
- 月度、季度、年度与自定义区间报告快照，支持生成前预览、章节选择、备注、搜索筛选、跨报告对比和 Markdown 文件导出；
- 自定义分类和标签、本地档案、默认记账值、分析口径偏好、数据健康审计与修复、4种主题模式、12种主题色、隐私模式、声音和减少动态效果；
- 压缩 `.qhb` 全量备份、Android 文件选择器导入，以及旧版 Qinghe JSON 兼容导入；
- Android 私有文件原子写入，避免普通覆盖写入中断后直接损坏主文件；
- Android 桌面概览小组件，展示总资产和本月收支。

## 原仓库还原结论

原仓库本地核心能力已按功能语义逐项映射；Supabase、登录、注册和管理员按需求主动移除。详细证据、文件映射与边界见：

- `FEATURE_MATRIX.md`
- `docs/11_原仓库功能逐项还原审计.md`
- `FINAL_VERIFICATION_REPORT.md`

## 验证与技术文档

- `docs/18_微信支付宝流水导入与对账.md`：真实样例格式、字段映射、标签和去重规则；
- `docs/20_微信支付宝流水导入实施计划与验收报告.md`：任务拆解、完成状态、退款口径和真机验收步骤；
- `STATEMENT_SAMPLE_VALIDATION.txt`：对用户样例执行的隐私安全结构核验；
- `SELF_CHECK_REPORT.md`：离线静态检查结果；
- `FINAL_VERIFICATION_REPORT.md`：功能覆盖、差异和当前环境验证边界。

## 工程原则

- 金额始终使用整数“分”，不使用 `double` 保存账本金额；
- 交易新增、编辑、删除和报销均集中在 `LedgerStore` 中处理钱包反向回滚；
- UI 不直接修改余额；
- 数据默认完全离线；
- 首页与通用卡片已改为低开销渐变/实色面板，避免实时背景采样和大面积模糊；
- 第三方依赖尽量保持最少，以降低环境与插件冲突。

## 与 Valora 对齐的构建基线

- Android `minSdk 24`；
- Gradle `8.14`；
- Android Gradle Plugin `8.11.1`；
- Kotlin Gradle Plugin `2.2.20`；
- Java/Kotlin JVM target `17`；
- 不再依赖第三方液态玻璃运行库；
- 使用 Valora 仓库的 `pubspec.lock` 作为解析基线。

Valora 没有在仓库中固定唯一 Flutter SDK 版本。因此本项目不额外引入 FVM 版本，以免与你当前能编译 Valora 的 Flutter 安装产生第二套环境。请直接使用当前能够构建 Valora 的 Flutter SDK。

## 目录

```text
lib/
├── app.dart
├── main.dart
├── core/                 主题和设计令牌
├── models/               账本实体、金额与兼容解码
├── services/             Android MethodChannel 存储桥
├── state/                单向状态和业务闭环
├── widgets/              青荷通用视觉组件
└── features/
    ├── home/
    ├── transactions/
    ├── wallets/
    ├── budgets/
    ├── calendar/
    ├── goals/
    ├── analytics/          基础分析 + 高级分析工作台
    ├── reports/            生成器、中心、详情和对比
    ├── import/             微信/支付宝流水解析、预览、标签分类和批次导入
    └── settings/           偏好、分类标签、数据健康和关于
```

## 一键构建 Debug APK

Windows：

```bat
build_windows.bat
```

Linux/macOS：

```bash
chmod +x build_android.sh android/gradlew
./build_android.sh
```

输出位置：

```text
build/app/outputs/flutter-apk/app-debug.apk
```

脚本会执行：

```text
flutter pub get

dart format --set-exit-if-changed .
flutter analyze
flutter test
flutter build apk --debug
```

若你只是想先验证能否安装，可把格式检查的 `--set-exit-if-changed` 去掉，或直接执行 `flutter build apk --debug`。

## Release APK

工程在没有 `android/key.properties` 时，会使用 Debug 签名构建 release，方便本地性能测试：

```bash
flutter build apk --release
```

正式发布必须复制 `android/key.properties.example` 为 `android/key.properties`，填写自己的 keystore，且不要提交 keystore 或口令。

## 本地数据

Android 原生侧保存文件：

```text
<app-private-files>/qinghe_ledger.json
```

备份导入导出与报表保存通过 Android Storage Access Framework 完成，不需要存储权限。Manifest 已关闭 Android 自动云备份，避免私人账本被系统默认上传。

## 验证状态

当前交付环境没有 Flutter 和 Dart 命令，因此不能诚实地宣称已经在沙盒内编译出 APK。已经完成的检查记录在 `SELF_CHECK_REPORT.md`；请在本机运行构建脚本完成最终编译验证。


## 增强模块文档

- `docs/14_高级分析工作台与指标实现.md`
- `docs/15_报告中心生成对比与导出.md`
- `docs/16_设置数据健康与偏好系统.md`
- `docs/17_本次功能补全变更与验收.md`


## 版本变更

- `CHANGELOG.md`：记录主要版本、流水导入、内置图标迁移与 1.6.0 交互性能重构。


## 图标来源与许可

青荷记账的导航、操作、分析、报告、设置、流水导入和分类图标来自 [Phosphor Icons](https://phosphoricons.com)。本工程直接使用用户提供的 Phosphor Icons 2.1 字体归档，并在构建前裁剪为仅包含应用实际需要图标的 Regular、Bold、Fill 三个子集；不再依赖第三方 Flutter 图标包，也不会把完整的 1,500 余枚图标全部打入 APK。

- 来源：https://phosphoricons.com
- 上游许可：MIT License，Copyright (c) 2020-2024 Phosphor Icons。
- 子集清单：`assets/fonts/ICON_SUBSET_MANIFEST.json`。
- 完整许可：`licenses/PHOSPHOR_ICONS_LICENSE.txt` 与 `THIRD_PARTY_NOTICES.md`。
- 设置页提供“鸣谢与开源许可”入口；自定义分类的图标选择器直接读取内置的精简 Phosphor 图标目录。
- 实施与验收：`docs/21_Phosphor内置图标迁移与验收.md`。
- Android 桌面启动图标仍是青荷记账自身品牌资产，不使用 Phosphor 标志作为应用 Logo。
