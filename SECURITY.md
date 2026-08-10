# 安全政策

## 支持范围

当前主要维护 GitHub `main` 分支和最新公开 Release。历史 Vue 版本仅在
`legacy-vue` 分支留档，不再作为活跃维护版本。

## 报告安全问题

请优先使用 GitHub 的
[Private vulnerability reporting](https://github.com/QuentinCrane/Qinghe-Ledger/security/advisories/new)。
如果该入口不可用，请通过维护者 GitHub 主页提供的私密联系方式沟通。

不要在公开 Issue 中提交：

- 真实微信、支付宝账单或 Qinghe 备份。
- 姓名、账号、商户、订单号、设备路径或其他身份信息。
- `local.properties`、签名密钥、keystore 密码或环境变量。
- 可直接复用的攻击细节或未完成修复的利用代码。

普通 UI、构建、导入兼容或不含敏感数据的崩溃问题可以使用公开 Issue 模板。

## 安全边界

- Release 版本不申请网络权限，账本默认保存在 Android 应用私有目录。
- 导入与导出通过 Android Storage Access Framework，由用户明确选择文件。
- Android 自动云备份被关闭。
- 签名材料和本地 SDK 配置只应保存在开发者设备或 CI Secret 中。
- 引入网络、远程服务、数据收集或第三方 SDK 前必须单独完成隐私和威胁评估。
