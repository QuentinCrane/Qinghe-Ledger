# 青荷记账 Flutter 重写版：自检报告

> 自检日期：2026-07-23  
> 自检范围：Flutter/Dart 源码、Android 工程、数据模型、账务闭环、旧备份兼容、分析模块、技术文档与交付结构。

## 1. 结论摘要

当前工程已完成离线条件下能够执行的全部结构化自检：

- 原仓库本地核心页面和 Store 已建立逐项功能映射；
- 收入、支出、钱包、预算、预算小项、报销、目标、报告的核心实体已实现；
- 新增、编辑、删除和报销对钱包的正向与反向影响集中在 `LedgerStore`；
- 预算占用统一使用净支出，即原始支出减已报销金额；
- Schema v1–v6 与旧 Qinghe 顶层字段均有兼容路径；
- 数据分析与可视化已拆为纯计算引擎、图表绘制和页面组合三层；
- Android 构建基线与 Valora 当前公开配置对齐；
- 运行时代码中没有 `TODO`、`FIXME`、`UnimplementedError` 或占位抛错。

但本环境没有 Flutter/Dart SDK 和 Android SDK，因此没有执行真正的 Dart 编译、`flutter analyze`、`flutter test` 或 APK 构建。本报告不会把文本扫描伪装成编译验证。

## 2. 环境检查

| 项目 | 结果 |
|---|---|
| Flutter CLI | 未安装/不可用 |
| Dart CLI | 未安装/不可用 |
| Java | 检测到 OpenJDK 21；项目目标为 JDK 17 |
| Python | 可用，用于离线结构检查和交付校验 |
| Android SDK | 未发现可直接调用的完整构建环境 |

最终编译应在目前能够正常构建 Valora 的同一套 Flutter Stable、JDK 17 和 Android SDK 环境中进行。

## 3. 工程规模

- Flutter 运行时源文件：41 个 Dart 文件；
- Dart 源码与测试合计：48 个文件；
- Dart 源码与测试总行数：26,678 行；
- Android 原生 Java 文件：3 个；
- 技术文档：00–24 共 25 份编号文档，另含 README、功能矩阵、变更日志、验证报告与交付清单；
- 自动化测试源码：实体、账务 Store、基础分析、高级分析、流水解析、流水导入与内置图标七个文件。

## 4. 离线静态检查结果

运行命令：

```bash
python3 tool/validation/static_check.py
```

检查覆盖：

1. 必需工程文件是否齐全；
2. `pubspec.yaml` 是否可解析；
3. `liquid_glass_easy` 是否锁定为 Valora 使用的 2.0.1；
4. Android XML 是否可解析；
5. AGP、Kotlin、Gradle、minSdk、JVM Target 是否对齐；
6. Dart/Java 括号、字符串和块注释是否闭合；
7. Dart 相对导入是否全部可解析到真实文件；
8. Android 启动图标、隐私 Manifest 和网络权限是否符合离线定位；
9. 金额、回滚、Schema、引用修复和原子写入关键标记是否存在；
10. 原仓库主要功能页面是否都有实现文件；
11. 功能矩阵是否同时记录已还原、主动删除和已知边界；
12. 测试是否覆盖钱包回滚、预算周期、Schema、模板、结算、报告和分析；
13. 运行时源文件中是否存在未实现占位；
14. README 中引用的最终报告是否真实存在；
15. Phosphor 字体子集和图标映射是否完整；
16. 1.8.0 圆角选择器、刷新、分析图表、浮动导航等修复标记是否齐全。

最终打包前要求：`failures=0`。

## 5. 账务闭环推演

### 5.1 新增支出

预期：

```text
新增支出 amount
→ 原钱包余额 -amount
→ 若绑定预算，则预算净占用增加 amount
→ 若标记待报销，则保留 expected，不立即增加钱包
```

对应：`LedgerStore.addEntry`、`_applyBaseEntry`、`LedgerEntry.budgetImpact`。

### 5.2 新增收入

预期：

```text
新增收入 amount
→ 钱包余额 +amount
→ 清除预算与报销字段
```

对应：`_normalizedEntry`。

### 5.3 编辑流水

预期：

```text
撤销旧交易钱包影响
→ 撤销旧报销钱包影响
→ 写入新交易
→ 应用新交易影响
→ 应用新报销影响
```

对应：`LedgerStore.updateEntry`。

### 5.4 删除已报销支出

预期：

```text
删除原支出
→ 原钱包补回原支出
→ 报销入账钱包扣回已报销金额
→ 预算净占用同步消失
```

对应：`LedgerStore.deleteEntry`。

### 5.5 部分报销

当前紧凑模型只有一个 `reimburseWalletId`。第一次报销决定目标钱包，后续部分报销固定沿用该钱包，从而保证编辑与删除能够准确回滚。跨多个钱包的分次报销需要独立报销明细表，已明确列为下一阶段模型升级，而不是暗中以错误方式支持。

## 6. 数据导入与兼容检查

已检查：

- 无 `schemaVersion` 的旧 Qinghe 备份按“元”解析；
- Schema v2–v6 的整数按“分”解析，避免重复乘 100；
- `expenses` 和重写版 `entries` 均可读取；
- `budgetsNested` 只有确实包含小项时才覆盖 `budgetItems`；
- 默认分类和旧自定义分类按 ID 去重合并；
- 旧分类别名映射到当前稳定 ID；
- `themeMode` 优先，兼容 `darkMode` 与 `isDarkMode`；
- `user.tags` 与顶层 `tags` 合并去重；
- 导入后修复不存在的钱包、预算、预算小项、分类与报销钱包引用；
- 已修正“先校验预算小项、后删除孤儿小项”可能留下悬空引用的问题，并增加回归测试。

## 7. 分析与可视化检查

分析引擎输出包括：

- 原始支出、净支出、收入、报销、现金流；
- 同比/环比差值与变化率；
- 笔均、中位数、日均、无支出日、波动系数；
- 分类支出、占比、笔数、笔均、上期对比；
- 钱包余额、周期流入、流出、报销和净流量；
- 预算实际消耗、时间进度、线性预测和风险；
- 消费热力图；
- 财务健康分；
- 可追溯的自动洞察。

图表实现包括：

- 交互式趋势图；
- 累计现金流；
- 分类环图；
- 消费热力图；
- 现金流桥；
- 钱包流向；
- 预算进度与预测。

页面不会在每个 `build` 中重新扫描全部账本，而是先生成聚合快照，再由绘制层消费。

## 7.1 高级分析与报告补全

第二轮新增 `DeepDiveEngine`、高级分析工作台、报告生成器、全屏报告详情、跨报告对比、Markdown 系统文件导出、设置偏好、分类标签和数据健康页面。静态检查将这些文件纳入必需功能清单。

## 7.2 官方流水导入检查

已针对用户提供的真实微信 XLSX 与支付宝 CSV 完成匿名结构核验：

- 微信表头位于第 16 行，342 条明细，包含原消费和退款入账双行；
- 支付宝为 GB18030，表头位于第 24 行，436 条明细，包含不计收支、0 元、退款和关闭/失败状态；
- 核验报告不输出商户、账号、订单号、商品或备注；
- 样例文件未进入交付包。

代码检查覆盖动态表头、UTF-8/GB18030、CSV 引号和换行、XLSX sharedStrings、日期序列、金额分制、失败状态、退款、中性、标签、分类、订单号去重、批次撤销和来源统计。平台退款已在基础分析、高级分析和报告中统一视为支出扣回，不计普通收入。

## 8. Android 检查

已确认工程包含：

- 与 Valora 对齐的 Gradle 8.14、AGP 8.11.1、Kotlin 2.2.20；
- `minSdk 24`；
- Java/Kotlin JVM Target 17；
- Gradle Wrapper JAR 与分发校验值；
- Debug/Profile 网络权限与 Release 主 Manifest 隔离；
- Android 私有文件原子写入；
- Storage Access Framework 导入导出；
- Android 桌面概览小组件；
- 深浅色启动主题和各密度启动图标；
- 正式 Manifest 禁止 Android 自动云备份且不申请 Internet 权限。

## 9. 未能在当前环境证明的事项

以下必须在用户本机验证：

- Dart 类型推断与第三方 API 是否通过编译；
- `liquid_glass_easy 2.0.1` 在当前 Flutter Stable 上的实际渲染；
- `flutter analyze` 是否为零警告；
- 全部 `flutter test` 是否通过；
- Debug/Release APK 是否成功生成；
- Android 7.0、主流 Android 13–16 设备上的真实显示；
- 60/90/120Hz 真机帧时间；
- 大数据量下的启动、滚动、备份和分析耗时。

## 10. 本机最终验证命令

```bash
flutter pub get
dart format --set-exit-if-changed .
flutter analyze
flutter test
flutter build apk --debug --no-pub
flutter build apk --release --no-pub
```

也可直接执行：

```bash
./build_android.sh
```

或 Windows：

```bat
build_windows.bat
```
## 12. Phosphor 内置图标复验

- 输入来源：用户提供的 `phosphor-icons(1).zip`；
- 运行时依赖：已移除 `phosphoricons_flutter`；
- Material Icons：`lib/` 中直接引用为 0；
- 内置字形：Regular 221、Bold 11、Fill 5，共 237；
- 字体文件总大小约 40 KB；
- 自定义分类：170 个财务与生活相关图标，可搜索、选择并保持旧 key 兼容；
- 鸣谢：README 与设置页均展示 `https://phosphoricons.com`；
- 许可：保留 MIT License 与逐字形清单。

详细见 `docs/19_Phosphor图标系统桌面图标与许可.md` 与 `docs/21_Phosphor内置图标迁移与验收.md`。

## 13. 最新机器输出

```text
Qinghe offline static check
================================
[PASS] Required project files present (54)
[PASS] pubspec.yaml parsed and core dependency versions verified
[PASS] Valora-derived lockfile baseline verified
[PASS] Android XML parsed successfully (11 files)
[PASS] Android toolchain versions match the Valora baseline
[PASS] Dart/Java delimiter and string scan passed (52 Dart, 4 Java)
[PASS] All relative Dart imports resolve
[PASS] Launcher resources and privacy manifest settings verified
[PASS] Core money, rollback, import and atomic-write safety markers present
[PASS] Major Qinghe feature pages present (29)
[PASS] Embedded Phosphor subset verified (237 glyphs; no Material icon references)
[PASS] 1.8 rounded selectors, refresh, targeted analytics, robust charts and floating navigation verified
[PASS] Feature matrix and original-repository audit cover restored, removed and bounded capabilities
[PASS] Source tests cover rollback, period filtering, schema preferences, settlement and analytics
[PASS] No TODO/FIXME/unimplemented placeholders in runtime source
[PASS] README final report references resolve to real files
--------------------------------
passes=16 warnings=0 failures=0
```


## 11. 1.8.0 针对性复核

- 导入起止日期文本使用 `Expanded + FittedBox`，避免窄屏和大字体越界；
- 青荷选择器支持圆角字段、圆角选项和可滚动大列表，并支持可空选项；
- 项目内所有剩余 `DropdownButton` 均显式设置 18 圆角；
- `Wallet.icon` 可备份、恢复，并对旧钱包按类型提供图标回退；
- 预算小项图标和钱包图标均可调用完整 Phosphor 选择器；
- 分析日历按钮调用 `showDatePicker`；
- 累计现金流处理空数据、单点和零跨度；分类结构改为横向排行；
- 手动刷新会从本地私有存储重新读取，派生重算会修复引用后重新持久化；
- 运行时仍为 0 个装饰性 Gradient 引用。


## 计算逻辑审计追加项

- 中央计算模块存在且被分析、报告和 Store 共用；
- 预算删除测试覆盖流水保留、钱包不变和结算档案选项；
- 超额平台退款测试覆盖净支出下限与真实现金流；
- 预算预测测试覆盖首尾自然日和周期结束；
- 健康分测试覆盖 0–100 边界；
- 完整结果见 `CALCULATION_AUDIT_REPORT.md`。


## 14. 1.9.1 支付宝方向与计算复核

- 真实支付宝样例匿名验证：6 条明确有效收入、176 条余额宝收益、6 条中性资金划转；
- 收益与转账使用不同规则，不会再把收益显示为支出；
- 历史修复回归测试覆盖钱包不变和批次汇总重算；
- 不计收支排除预算占用和结算；
- 重复与跳过计数互斥；
- 日均值在基础与高级分析中统一四舍五入；
- 计算审计已补充报销时间归属和分桶净支出的已知边界。
