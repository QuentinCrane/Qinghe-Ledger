# 青荷记账 Flutter 重写版

这是对 `QuentinCrane/Qinghe-Ledger` 的 Android 优先、离线优先 Flutter 全量重写。工程不依赖 Supabase，不需要账号系统，不申请网络权限，核心数据保存在 Android 应用私有目录，并支持 JSON 文件导入与导出。

## 微信 / 支付宝流水导入

应用支持直接导入真实个人对账文件，并将其转换为青荷流水，随后自动进入交易列表、预算口径、分析工作台和报告中心。

- 微信：`服务 → 钱包 → 账单 → 更多（三个点） → 下载账单 → 用于个人对账`，当前官方导出通常为 `.xlsx`。
- 支付宝：`我的 → 账单 → 更多（三个点） → 开具交易流水证明 → 用于个人对账`，当前官方导出通常为 GB18030 编码 `.csv`。
- 导入前可选择目标钱包、批次标签、平台标签、原始分类标签、支付方式标签、默认分类、自动分类、是否导入不计收支、是否影响钱包余额、重复交易策略和批次备注。
- 每笔流水可在预览中单独取消、改分类或增加标签；完成后可按批次一键撤销。
- 退款、中性流水、失败/关闭交易和 0 元记录会按独立规则处理，详细口径见 `docs/18_微信支付宝流水导入与对账.md`。
- 支付宝“余额宝收益发放”虽然在官方 CSV 中标为“不计收支”，应用会识别为投资收入；余额宝自动转入和账户互转仍保持中性，不会变成支出。
- 如果曾用旧版本导入，可进入 `设置 → 备份与维护 → 数据健康与维护 → 修复支付宝投资收益方向` 原地修复；该操作不会改变钱包余额。

> 对账文件可能包含真实姓名、账号、商户和订单号。解析全程在本机完成，项目交付包不包含任何用户样例账单。

## 已实现功能

- 首页总资产、本月收支、预算进度和最近流水；
- 快速记录收入与支出；
- 流水搜索、筛选、编辑和删除；
- 多钱包管理以及交易余额联动；
- 月度/自定义周期预算、预算小项编辑、预算占用、模板、正式结算、归档、恢复和可控删除；
- 待报销、部分报销、全部报销以及预算净消耗；
- 日历式流水查看；
- 储蓄目标管理；
- 多周期趋势、分类结构、现金流、预算预测、消费热力图、钱包流向和自动洞察；
- 高级分析工作台：自定义日期、钱包/分类/标签筛选、星期与时段分布、周期性消费、异常大额、报销账龄、数据质量；
- 月度、季度、年度与自定义区间报告快照，支持生成前预览、四阶段封存仪式、报告编号、章节选择、备注、搜索筛选、跨报告对比和 Markdown 文件导出；
- 自定义分类和标签、本地档案、默认记账值、分析口径偏好、数据健康审计与修复、4种主题模式、12种主题色、隐私模式、声音和减少动态效果；
- JSON 全量备份、Android 文件选择器导入和旧版 Qinghe JSON 兼容导入；
- Android 私有文件原子写入，避免普通覆盖写入中断后直接损坏主文件；
- Android 桌面概览小组件，展示总资产和本月收支。

## 原仓库还原结论

原仓库本地核心能力已按功能语义逐项映射；Supabase、登录、注册和管理员按需求主动移除。详细证据、文件映射与边界见：

- [功能矩阵](docs/project/FEATURE_MATRIX.md)
- `docs/11_原仓库功能逐项还原审计.md`
- [最终功能核验报告](docs/audits/FINAL_VERIFICATION_REPORT.md)

## 验证与技术文档

- `docs/18_微信支付宝流水导入与对账.md`：真实样例格式、字段映射、标签和去重规则；
- `docs/20_微信支付宝流水导入实施计划与验收报告.md`：任务拆解、完成状态、退款口径和真机验收步骤；
- [流水样例核验](docs/validation/legacy/STATEMENT_SAMPLE_VALIDATION.txt)：对用户样例执行的隐私安全结构核验；
- [自检报告](docs/audits/SELF_CHECK_REPORT.md)：离线静态检查结果；
- [最终功能核验报告](docs/audits/FINAL_VERIFICATION_REPORT.md)：功能覆盖、差异和当前环境验证边界；
- [计算审计报告](docs/audits/CALCULATION_AUDIT_REPORT.md)：金额、钱包、退款、预算、报告和分析的逐公式审计。

## 工程原则

- 金额始终使用整数“分”，不使用 `double` 保存账本金额；
- 交易新增、编辑、删除和报销均集中在 `LedgerStore` 中处理钱包反向回滚；
- UI 不直接修改余额；
- 数据默认完全离线；
- 界面采用纯色层级、细边框与轻阴影，不使用大面积装饰性渐变或列表实时模糊；
- 第三方依赖尽量保持最少，以降低环境与插件冲突。

## 与 Valora 对齐的构建基线

- Android `minSdk 24`；
- Gradle `8.14`；
- Android Gradle Plugin `8.11.1`；
- Kotlin Gradle Plugin `2.2.20`；
- Java/Kotlin JVM target `17`；
- `liquid_glass_easy 2.0.1`；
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

需要生成可分享的源码归档时，先确保 Git 工作树干净，再执行：

```bash
python tool/packaging/create_release.py
```

归档、文件清单和 SHA-256 校验信息会写入 `dist/releases/`。脚本仅打包
Git 已跟踪文件，并拒绝纳入签名文件、本机 SDK 配置和构建缓存。

正式发布必须复制 `android/key.properties.example` 为 `android/key.properties`，填写自己的 keystore，且不要提交 keystore 或口令。

## 本地数据

Android 原生侧保存文件：

```text
<app-private-files>/qinghe_ledger.json
```

导入导出通过 Android Storage Access Framework 完成，不需要存储权限。Manifest 已关闭 Android 自动云备份，避免私人账本被系统默认上传。

## 验证状态

当前本机环境已能够执行 Flutter、Dart 和 Android Release 构建。每次发布仍应从最新提交重新运行分析、测试和 APK 构建；历史验证边界记录在 [自检报告](docs/audits/SELF_CHECK_REPORT.md)。


## 增强模块文档

- `docs/14_高级分析工作台与指标实现.md`
- `docs/15_报告中心生成对比与导出.md`
- `docs/16_设置数据健康与偏好系统.md`
- `docs/17_本次功能补全变更与验收.md`


## 版本变更

- `CHANGELOG.md`：记录主要版本、流水导入、图标迁移、性能优化与 1.8.0 交互重构。


## 图标来源与许可

青荷记账的导航、操作、分析、报告、设置、流水导入和分类图标来自 [Phosphor Icons](https://phosphoricons.com)。本工程直接使用用户提供的 Phosphor Icons 2.1 字体归档，并在构建前裁剪为仅包含应用实际需要图标的 Regular、Bold、Fill 三个子集；不再依赖第三方 Flutter 图标包，也不会把完整的 1,500 余枚图标全部打入 APK。

- 来源：https://phosphoricons.com
- 上游许可：MIT License，Copyright (c) 2020-2024 Phosphor Icons。
- 子集清单：`assets/fonts/ICON_SUBSET_MANIFEST.json`。
- 完整许可：`licenses/PHOSPHOR_ICONS_LICENSE.txt` 与 `THIRD_PARTY_NOTICES.md`。
- 设置页提供“鸣谢与开源许可”入口；自定义分类的图标选择器直接读取内置的精简 Phosphor 图标目录。
- 实施与验收：`docs/21_Phosphor内置图标迁移与验收.md`。
- Android 桌面启动图标仍是青荷记账自身品牌资产，不使用 Phosphor 标志作为应用 Logo。

## 1.6.0 体验与性能优化

- 流水导入改为四步向导，并支持日期范围筛选和每页 20 条的嵌套分页预览；
- 设置页调整为二级分类入口，不再把所有开关铺在同一页面；
- 分析卡片和分区均提供详情入口；
- 使用低成本纯色 Surface 替代列表实时模糊，首页余额卡不再使用渐变；
- 底部新增按钮移到右下角，不再遮挡预算导航；
- 统一缩小标题与正文排版；
- 备份默认使用 `.qinghe` 扩展名，内部仍为带 Schema 版本的 JSON，兼容旧 JSON 恢复。

## 1.7.0 筛选、分析与视觉重构

- 流水筛选统一为类型、来源、金额、分类和标签五个展开按钮；金额支持快捷区间与自定义上下限；
- 流水页直接提供微信/支付宝导入和编号下载引导；导入时间支持全部、最近 1/3/6 个月、本年度与自定义范围；
- 标签分页展示，自定义分类提供 170 个 Phosphor 图标选择；
- 分析模块新增支出、收入、现金流、结余率、节奏、热力图、分类、钱包、预算、报销、目标与洞察的独立详情页；
- 高级分析筛选默认折叠，并使用趋势、累计现金流、现金流桥、构成条、棒棒糖分布、排行和风险卡等不同图形；
- 首页最近流水缩减并简化副信息，收入/支出改为横向紧凑卡；
- 页面背景与核心卡片全部改为纯色中性层级，不再使用装饰性渐变。

详细说明见 `docs/23_流水筛选分析跳转与纯色视觉重构.md`。

## 1.8.0 交互修复

- 保持 1.7.0 的纯色设计，不再改变整体视觉方向；
- 日期卡片不再溢出，选择器统一为圆角底部面板；
- 新建预算、预算小项和钱包使用大尺寸圆角表单；
- 钱包和预算小项可自定义 Phosphor 图标；
- 流水页仅保留顶部导入入口；
- 分析日期按钮可选择实际日期；
- 消费节奏和高级分析增加更多针对性图表；
- 账本设置支持手动刷新和重新计算；
- 底部导航恢复浮动样式。

## 1.9.0 预算删除、报告封存与计算统一

- 预算可安全删除，流水和钱包不受影响，结算档案可选择保留；
- 报告生成增加封面、结果揭晓、关键词故事和封存完成四个阶段；
- 全部核心财务公式集中到 `lib/core/finance_calculations.dart`；
- 详细公式与边界见 `docs/audits/CALCULATION_AUDIT_REPORT.md` 和 `docs/25_预算删除报告仪式与计算审计.md`。


## 1.9.1 支付宝方向与计算审计修复

- 支付宝明确标记的收入始终作为收入；
- 余额宝收益、利息和分红从“不计收支”纠正为投资收入；
- 余额宝转入、账户互转和换货基继续保持中性；
- 历史误导入记录可在数据健康页原地修复，钱包余额不变；
- 预算统计排除不计收支；
- 导入批次的跳过与重复分别计数；
- 日均、净支出、现金流和健康分继续使用统一计算模块。

详细见 `docs/26_支付宝收入方向修复与样例验收.md` 和 `docs/audits/CALCULATION_AUDIT_REPORT.md`。
