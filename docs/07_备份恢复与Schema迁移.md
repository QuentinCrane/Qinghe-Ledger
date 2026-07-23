# 备份、恢复与 Schema 迁移

## 1. 存储位置

Android 私有主文件：

```text
<app-files>/qinghe_ledger.json
```

辅助文件：

```text
qinghe_ledger.tmp   // 新快照临时文件
qinghe_ledger.bak   // 提交期间的旧快照
```

支付平台原始 XLSX/CSV 只通过 Android Storage Access Framework 临时读取，不会复制到长期私有存储，也不会写进应用备份。

## 2. 原子写入过程

`MainActivity.writePrivateFile`：

1. 将完整 JSON 写入 `.tmp`；
2. `flush()`；
3. `FileDescriptor.sync()`；
4. 删除旧 `.bak`；
5. 主文件改名为 `.bak`；
6. `.tmp` 改名为主文件；
7. 删除 `.bak`。

异常时尽量将 `.bak` 恢复为主文件。启动读取时，如果主文件不存在，会尝试恢复 `.bak`，再尝试 `.tmp`。

## 3. 导出

Flutter 调用：

```text
PlatformStorage.exportFile(exportJson())  // Android 层写入压缩 QHB
```

Android 使用 `ACTION_CREATE_DOCUMENT`：

- 用户选择保存位置；
- 默认 MIME 为 `application/octet-stream`；
- JSON 在 Android 原生层使用 GZIP 压缩；
- 不需要传统存储权限；
- 默认文件名 `qinghe-ledger-backup.qhb`。

`.qhb` 不是私有二进制数据库：解压后仍是带 `schemaVersion` 的 UTF-8 JSON，便于迁移、兼容和故障恢复。

## 4. 导入

Android 使用 `ACTION_OPEN_DOCUMENT` 读取文件；若检测到 GZIP 文件头则先解压，否则按旧版纯 JSON 读取。Flutter 层随后执行：

1. `jsonDecode`；
2. 检测 `schemaVersion`；
3. 统一金额单位；
4. 解析各实体；
5. 合并默认分类；
6. 先清理孤立预算小项，再修复流水引用；
7. 校验默认钱包和默认分类；
8. 重新持久化为当前 Schema v6。

导入不是简单覆盖文件，而是经过模型验证与规范化。

## 5. 当前 Schema v6 顶层结构（兼容 v1–v5 与旧 Qinghe 无版本文件）

```json
{
  "schemaVersion": 6,
  "meta": {
    "version": "1.0.0",
    "exportDate": "2026-07-23T00:00:00.000Z",
    "platform": "mobile",
    "moneyUnit": "cent"
  },
  "wallets": [],
  "categories": [],
  "expenses": [],
  "budgets": [],
  "budgetItems": [],
  "budgetTemplates": [],
  "budgetSettlements": [],
  "goals": [],
  "reports": [],
  "importBatches": [],
  "theme": {
    "themeMode": "system",
    "themeColor": "emerald",
    "themeIntensity": "bold",
    "layoutDensity": "standard",
    "defaultWalletId": "wallet-cash",
    "defaultExpenseCategoryId": "food",
    "defaultIncomeCategoryId": "salary",
    "defaultEntryType": "expense",
    "analyticsRangeDays": 90,
    "analyticsUseNetExpense": true,
    "showCents": true,
    "confirmBeforeDelete": true,
    "showHealthScore": true,
    "launcherIconId": "default",
    "reducedMotion": false
  },
  "user": {},
  "tags": [],
  "budgetsNested": [],
  "archivedBudgets": [],
  "activeBudgets": [],
  "stats": {}
}
```

所有金额均为整数分。

## 6. 版本演进

### Schema v1：旧版元值

- 无版本或版本小于 2 的旧 Qinghe 文件按“元”解释金额；
- 导入时乘 100 转为整数分。

### Schema v2：整数分

- 金额统一改为整数分；
- 防止浮点累计误差。

### Schema v3：预算与本地档案增强

- 预算模板；
- 预算结算档案；
- 更完整的本地用户档案和报告字段。

### Schema v4：偏好与详细报告

- 默认钱包、收入分类和支出分类；
- 默认新建流水类型；
- 高级分析默认区间与原始/净支出口径；
- 金额小数、危险操作确认、健康分偏好；
- 报告章节、备注、逐日快照和建议。

### Schema v5：视觉呈现偏好

- 启动图标选择；
- 主题强度、布局密度、定时深色等呈现偏好继续稳定化。

### Schema v6：微信/支付宝流水导入

流水新增：

```text
source
external_id
counterparty
original_category
payment_method
transaction_status
raw_note
import_batch_id
affects_balance
exclude_from_analytics
is_refund
```

顶层新增 `importBatches`，用于保存导入来源、文件名、批次统计、目标钱包、标签、日期区间和撤销依据。

旧备份缺少这些字段时采用安全默认值：手工来源、影响余额、参与统计、非退款。

## 7. 金额单位识别

旧版参考：<https://github.com/QuentinCrane/Qinghe-Ledger/blob/main/app/EXPORT_JSON_SCHEMA.md>

- `schemaVersion >= 2`：金额按整数分读取；当前导出版本为 `6`；
- 缺少版本或 `< 2`：金额按元读取并乘 100；
- 即使新版数值以 `1234.0` 表示，也按 1234 分规范化。

必须避免：

- 将新版 1299 分再次乘 100；
- 将旧版 12.99 元直接解释为 12 分；
- 余额、流水、预算和报告混用不同单位。

## 8. `budgetsNested` 兼容

旧版可能同时导出：

- `budgets`；
- `budgetItems`；
- `budgetsNested`。

只有 `budgetsNested` 实际含有小项时，才优先展开嵌套 items；否则保留独立 `budgetItems`，避免空嵌套覆盖有效数据。

## 9. 导入批次兼容与撤销

Schema v6 的 `importBatches` 只保存批次审计信息，真实流水仍在 `expenses` 中。撤销时通过每笔流水的 `import_batch_id` 定位，并按照其 `affects_balance` 反向回滚。

导入批次本身不保存原始支付平台文件，也不保存完整原始行。订单号、商户和状态等只保留在对应流水的结构化字段中。

## 10. 恢复安全建议

当前 UI 应：

- 提示导入 JSON 会替换现有账本；
- 建议先导出当前数据；
- 捕获 JSON 格式错误；
- 显示恢复后的钱包、流水、预算和导入批次数量；
- 不展示包含隐私数据的完整异常堆栈。

支付平台流水导入与完整账本恢复是两个入口：前者增量添加交易，后者替换整个账本，不能混用。

## 11. 数据损坏处理

若主文件无法解析，当前初始化会回退种子数据。正式长期使用前建议进一步实现：

1. 不立即覆盖损坏文件；
2. 保存为 `corrupt-<timestamp>.json`；
3. 尝试 `.bak`；
4. 向用户显示恢复入口；
5. 允许导出损坏文件供修复；
6. 增加加密备份和迁移日志。
