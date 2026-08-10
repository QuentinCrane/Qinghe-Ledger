<p align="center">
  <img src="./android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png" width="104" alt="青荷记账应用图标">
</p>

<h1 align="center">青荷记账</h1>

<p align="center">Android 优先、完全本地的 Flutter 个人记账应用</p>

<p align="center">
  <img alt="Android" src="https://img.shields.io/badge/platform-Android-3DDC84?logo=android&logoColor=white">
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-stable-02569B?logo=flutter&logoColor=white">
  <img alt="版本" src="https://img.shields.io/badge/version-1.9.1-2E8B70">
  <img alt="本地优先" src="https://img.shields.io/badge/privacy-local--first-111827">
  <img alt="许可证" src="https://img.shields.io/badge/license-Apache--2.0-blue">
</p>

<p align="center">
  <a href="README.md">English</a> · <a href="README.zh-CN.md">中文</a>
</p>

## 项目概览

青荷记账是一款 Android 优先、离线优先的个人财务应用。账本保存在应用私有目录，
不需要账号，提供本地流水导入、预算、分析、报告、备份和数据维护能力。

当前 Flutter 改进版位于仓库
[`main`](https://github.com/QuentinCrane/Qinghe-Ledger/tree/main) 分支；原 Vue
套壳版本完整保存在
[`legacy-vue`](https://github.com/QuentinCrane/Qinghe-Ledger/tree/legacy-vue)
分支，作为历史留档。

### 功能范围

- 快速记录收入和支出，支持分类、标签、钱包和默认记账值
- 流水搜索、组合筛选、编辑、删除和日历视图
- 月度或自定义周期预算、模板、结算、归档与报销净消耗
- 储蓄目标、钱包管理和流水余额联动
- 收支趋势、分类结构、现金流、热力图、预算、报销、目标和数据诊断分析
- 月度、季度、年度和自定义区间报告，支持快照、对比、备注与 Markdown 导出
- 本地档案、主题、隐私模式、减少动态效果、数据健康检查与修复
- JSON / Qinghe 全量备份与恢复
- Android 桌面账本概览小组件

### 微信 / 支付宝流水导入

应用支持导入微信支付和支付宝导出的个人对账文件。导入预览可选择钱包、分类、
标签和日期范围，并处理重复流水、中性流水和批次撤销。

- 微信个人对账文件通常为 `.xlsx`
- 支付宝个人对账文件通常为 GB18030 编码 `.csv`
- 解析、分类和去重全程在设备本地完成
- 真实账单可能包含姓名、账号、商户和订单号，请勿上传到公开 Issue

详细口径见[微信支付宝流水导入与对账](docs/18_微信支付宝流水导入与对账.md)。

### 隐私与账务边界

- 不提供账号、广告、订阅、云同步或远程授权
- Release Manifest 不申请网络权限
- 金额统一使用整数“分”，不用浮点数保存账本余额
- 钱包回滚和余额联动集中在 `LedgerStore`，界面层不直接修改余额
- 关闭 Android 自动云备份，避免系统默认上传私人账本
- 导入导出通过 Android 系统文件选择器完成，不申请宽泛存储权限

## 下载与构建

已发布安装包和版本说明位于
[GitHub Releases](https://github.com/QuentinCrane/Qinghe-Ledger/releases)。

### 环境要求

- Flutter stable，Dart 3.3 或更高
- JDK 17
- Android SDK
- 安装设备为 Android 7.0 / API 24 或更高

### 构建 Debug APK

```bash
git clone https://github.com/QuentinCrane/Qinghe-Ledger.git
cd Qinghe-Ledger
flutter pub get
flutter build apk --debug
```

输出位置：

```text
build/app/outputs/flutter-apk/app-debug.apk
```

[`tool/build/`](tool/build/) 中的脚本会依次执行格式检查、静态分析、测试和
Debug APK 构建，适合作为严格的本地提交前检查。

### Release 签名

没有 `android/key.properties` 时，本地 Release 构建会回退到 Debug 签名，
仅适合性能测试。正式分发前：

1. 将 `android/key.properties.example` 复制为 `android/key.properties`
2. 填写本机 keystore 路径与口令
3. 确保属性文件、keystore 和密码不进入 Git
4. 执行 `flutter build apk --release`

生成仅包含 Git 已跟踪文件的源码归档：

```bash
python tool/packaging/create_release.py
```

## 仓库结构

```text
.
├── .github/                Issue 与 Pull Request 模板
├── android/                Android 宿主、小组件、图标和签名示例
├── assets/                 启动图标选项与内置图标字体子集
├── docs/                   架构、账务口径、审计和历史资料
├── lib/
│   ├── core/               主题、动效、财务计算和通用工具
│   ├── features/           按用户工作流划分的功能模块
│   ├── models/             账本实体与兼容解码
│   ├── services/           Android 平台与文件服务桥接
│   ├── state/              LedgerStore 与应用状态
│   └── widgets/            青荷通用 UI 组件
├── licenses/               第三方许可证原文
├── test/                   单元、解析、计算和布局测试
├── tool/                   构建、验证、字体和发布工具
├── CHANGELOG.md
└── pubspec.yaml
```

建议从[文档索引](docs/README.md)开始。常用资料：

- [系统架构与模块边界](docs/01_系统架构与模块边界.md)
- [数据模型与账务不变量](docs/02_数据模型与账务不变量.md)
- [备份恢复与 Schema 迁移](docs/07_备份恢复与Schema迁移.md)
- [功能矩阵](docs/project/FEATURE_MATRIX.md)
- [计算审计报告](docs/audits/CALCULATION_AUDIT_REPORT.md)
- [版本变更](CHANGELOG.md)

## 参与贡献与安全反馈

修改账务、导入、隐私或存储行为前，请阅读
[CONTRIBUTING.md](CONTRIBUTING.md)。安全问题请按照
[SECURITY.md](SECURITY.md) 私下报告，不要在公开 Issue 中附上真实账单或备份。

## 许可证

青荷记账使用 [Apache License 2.0](LICENSE)。第三方来源与许可记录在
[NOTICE](NOTICE)、[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) 和
[`licenses/`](licenses/) 中。
