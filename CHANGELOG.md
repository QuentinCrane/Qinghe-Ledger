# Changelog

## 1.8.0+180 — 2026-07-23

- 保留 1.7.0 的纯色、无装饰性渐变设计，不调整整体视觉方向。
- 修复导入时间卡片文字溢出，并统一日期文本缩放与省略策略。
- 新增青荷圆角选择器，替换导入目标钱包、默认分类、钱包类型、预算计算方式和预算分类的系统直角下拉层。
- 新建预算改为大尺寸表单 Sheet；预算小项和钱包编辑改为接近全屏的圆角表单。
- 钱包与预算小项支持自定义 Phosphor 图标，钱包图标写入备份。
- 流水页移除重复的横向导入条，仅保留顶部导入按钮。
- 分析页日历按钮改为真实日期选择器。
- 消费节奏详情新增每日收支柱状图、平滑趋势、星期偏好、热力图和峰值日。
- 高级分析新增分段现金流、每日收支柱状图和稳定的分类横向排行。
- 修复累计净现金流在无宽度、空数据和单点数据下无法显示的问题。
- 账本与数据设置新增“手动刷新账本”和“重新计算派生数据”。
- 恢复纯色浮动底部导航，并保持右下角快速记账按钮。

## 1.7.0+170 — Compact filtering, targeted analytics and flat visual system

- 流水页新增金额区间筛选，并将类型、来源、金额、分类、标签统一为一排可展开筛选按钮。
- 微信/支付宝导入入口前移到流水页，下载步骤改为始终可见的编号路径；导入时间保留最近 1/3/6 个月、本年度和自定义日期。
- 导入流水标题只保留交易对方，订单号继续用于去重但不显示在名称中。
- 标签使用情况改为每页 18 个的分页展示。
- Phosphor 分类选择器扩充到 170 个可选图标，字体子集共 237 个字形。
- 分析卡片、图表、洞察、预算、报销和目标分别进入针对性的详情页面，不再全部跳往同一个工作台。
- 高级分析的范围与口径默认折叠，保留紧凑摘要；星期分布改为棒棒糖图，继续提供趋势、现金流、构成、热力和风险等不同图形。
- 首页最近流水缩减为 3 条并减少副信息；月度收入/支出使用同一行的紧凑布局，首页主要区域均可进入对应详情。
- 移除运行时全部装饰性渐变：背景、首页主卡、分析主卡、关于页和数据柱均改为纯色层级；图表面积填充使用单色低透明度。
- 主题 Surface 改为暖白/中性深灰，避免页面底部出现纯黑或大面积青绿色染色。

## 1.6.0+160 — Import wizard, settings hierarchy and performance stabilization

- Statement import is now a four-step wizard with source guidance, date-range selection, import rules and paginated record review.
- Import review shows 20 records per page instead of rendering the entire statement at once.
- Settings home is reduced to five primary categories with dedicated second-level pages.
- Analytics cards and section headers now expose detail navigation.
- Home balance hero no longer depends on real-time liquid-glass capture.
- Replaced list-wide BackdropFilter surfaces with low-cost opaque/translucent Material surfaces.
- Floating add action moved from center-docked to bottom-right to avoid covering the budget tab.
- Reduced typography scale across titles, body text and labels.
- Backup default extension changed to `.qinghe`; payload remains versioned JSON and old JSON files remain importable.
- Removed private signing and local SDK files from the delivery artifact.

# Changelog

## 1.5.0+150 — Embedded Phosphor icon subset

- 从用户提供的 Phosphor Icons 2.1 ZIP 生成 Regular、Bold、Fill 精简字体。
- 移除 `phosphoricons_flutter` 运行时依赖。
- 将全部 Feature 页面中的 Material `Icons.*` 替换为统一的 `QingheIcons`。
- 增加可搜索的自定义分类图标选择器，并保持旧分类 key 兼容。
- README、设置页、第三方声明与技术文档补充 Phosphor Icons 来源和 MIT 许可。
- 增加图标字体、目录唯一性和回退行为测试。


## 1.4.0+140 — 微信与支付宝官方流水导入

### 对账文件读取

- 新增微信“用于个人对账” XLSX 导入；
- 新增支付宝“用于个人对账” GB18030/UTF-8 CSV 导入；
- Android 原生层支持动态工作表、共享字符串、Excel 日期序列、带引号 CSV 和单元格换行；
- 单文件限制 25 MB、50,000 行，全程本机处理且不申请网络权限。

### 导入工作流

- 新增微信与支付宝逐步下载引导；
- 新增自动来源识别、目标钱包、自动分类、默认分类、整批标签和逐笔标签；
- 可选择平台标签、原始分类标签和支付方式标签；
- 新增逐笔勾选、逐笔分类覆盖、异常/退款/中性筛选和导入前汇总；
- 新增订单号优先去重、批次审计和整批撤销；
- 默认不修改当前钱包余额，用户可明确开启余额影响。

### 分析、报告与数据模型

- 交易列表新增微信/支付宝来源筛选与来源元数据搜索；
- 高级分析新增流水来源筛选和来源构成统计；来源净支出口径会扣除同平台退款；
- 导入流水自动进入首页、交易、日历、分类、标签、钱包、分析与报告；
- 报告将平台退款作为支出扣回而非普通收入，并冻结来源原始支出、报销、退款与净支出；
- Schema 升级到 v6，新增支付平台元数据和 `importBatches`；
- 编辑导入流水时保留来源、订单号、商户、平台分类、支付方式、状态、批次和余额策略。

### 测试与文档

- 使用真实用户样例完成匿名结构验证，样例文件不进入交付包；
- 新增解析、退款、中性、失败、标签、去重、批次计数和撤销回滚测试源码；
- 新增 `docs/18_微信支付宝流水导入与对账.md`。

## 1.1.0+110 — 分析、报告与设置详细补全

### 高级分析

- 新增自定义日期、钱包、分类和标签筛选；
- 新增原始支出/净支出口径切换；
- 新增星期、时段、标签分布；
- 新增周期性消费候选、IQR 异常大额；
- 新增报销账龄、待报销明细、预算线性风险预测；
- 新增数据质量提示和分析摘要复制。

### 报告

- 新增月度、季度、年度和自定义报告生成器；
- 新增生成前预览、章节选择和复盘备注；
- 新增全屏报告详情、趋势、累计现金流、分类、对比、健康拆解和建议；
- 新增报告搜索、筛选、排序和任意两份报告对比；
- 新增 Markdown 复制和系统文件保存。

### 设置与数据维护

- 新增默认流水类型、钱包、收入分类和支出分类；
- 新增分析默认范围、原始/净支出口径和健康分开关；
- 新增金额小数显示和删除确认偏好；
- 新增分类图标编辑、引用计数和标签汇总；
- 新增数据健康审计、引用修复、精确重复流水清理和诊断摘要；
- 新增关于与本地隐私说明。

### 数据与兼容

- 顶层备份 Schema 已由 v4 继续升级到 v6；
- 继续兼容无版本、v1、v2 和 v3 备份；
- 报告内部快照版本保持 `reportSchemaVersion: 3`；
- 完整自然周期才识别为月度、季度或年度报告；
- 通用 Android SAF 文档导出不新增插件和存储权限。

### 文档与验证

- 新增 4 份详细技术文档；
- 新增 Markdown 本地链接检查脚本；
- 扩展离线静态检查所需功能文件、Schema v6、深度分析和 Markdown 导出标记；
- 增加高级分析和报告周期识别测试源码。

## 1.0.0 — 首版 Flutter 全量重写

- 完成本地账本、钱包、交易、预算、模板、结算、报销、日历、目标、基础分析、报告、设置、JSON 导入导出和 Android 小组件；
- 移除 Supabase、登录、注册和管理员；
- 与 Valora Android 构建基线对齐。
