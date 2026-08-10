# 贡献指南

感谢你愿意改进青荷记账。本项目优先保证本地隐私、账务一致性和数据可恢复性。

## 本地开发

1. 安装 Flutter stable、JDK 17 和 Android SDK。
2. 执行 `flutter pub get`。
3. 使用 `flutter run` 调试，或执行 `flutter build apk --debug` 构建。

提交前建议运行：

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
python tool/validation/check_markdown_links.py
flutter build apk --debug --no-pub
```

仓库中的历史验收用例可能随着实现重构出现旧断言。遇到失败时，请区分本次引入的
回归与已有基线，并在 Pull Request 中列出实际通过和失败的检查。

## 产品与数据边界

- 不引入强制账号、广告、订阅、远程授权或默认云同步。
- 不上传账本、账单、备份或用户身份信息。
- 金额使用整数“分”，不要用 `double` 保存账本金额。
- 流水新增、编辑、删除、退款和报销应通过统一财务计算与 `LedgerStore` 闭环。
- 变更导入规则时，必须覆盖收入、支出、退款、中性流水、失败交易和重复交易。
- 变更备份 Schema 时，保留兼容解码或提供明确迁移路径。

## 隐私要求

请勿提交：

- 真实微信或支付宝账单、Qinghe 备份和用户档案。
- `android/local.properties`、`android/key.properties`、keystore 或密码。
- APK、AAB、构建缓存、IDE 配置和本机绝对路径。

测试导入功能时请使用人工构造或完成匿名化的数据，并再次检查姓名、账号、商户、
订单号和备注。

## 代码与文档

- 保持 `lib/features/` 的功能边界，不为了减少文件数量合并无关职责。
- 可复用财务公式放在 `lib/core/finance_calculations.dart` 或对应领域模块。
- 新增用户可见功能时同步 README、CHANGELOG 和相关技术文档。
- 文档中的旧 Vue 链接必须指向 `legacy-vue`，当前 Flutter 代码链接指向 `main`。
- 提交信息应简短说明目的，例如 `docs(repo): improve open-source entry points`。

## Pull Request

Pull Request 请说明：

- 解决的问题和不在范围内的内容。
- 涉及的账务、隐私、权限或迁移边界。
- 实际执行过的格式、分析、测试和构建命令。
- 尚存的已知失败及其是否为原有基线。
