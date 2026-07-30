# Phosphor 内置图标迁移与验收

## 1. 本次变更目标

1. 使用用户提供的 `phosphor-icons(1).zip` 作为唯一上游图标资源。
2. 将导航、操作、分析、报告、设置、流水导入和分类图标统一为 Phosphor Icons。
3. 不把完整图标包打入 APK，只嵌入应用实际需要的字形。
4. 自定义分类设置可以搜索并选择内置 Phosphor 图标。
5. 保留旧分类字符串 key，确保旧 JSON 备份继续显示正确图标。
6. README 和应用设置页明确鸣谢 https://phosphoricons.com。

## 2. 资源处理

从上游归档读取：

- `Fonts/regular/Phosphor.ttf`
- `Fonts/bold/Phosphor-Bold.ttf`
- `Fonts/fill/Phosphor-Fill.ttf`
- 三套 `selection.json`
- `LICENSE`

随后根据 `lib/core/qinghe_icons.dart` 的实际 glyph codepoint 生成字体子集。当前内置：

- Regular：221 个字形
- Bold：11 个字形
- Fill：5 个字形
- 合计：237 个字形

完整清单位于 `assets/fonts/ICON_SUBSET_MANIFEST.json`。原始 47 MB 图标归档和无关 PNG/SVG 不进入工程 ZIP。

## 3. 运行时架构

### 3.1 统一注册表

`lib/core/qinghe_icons.dart` 定义三套字体 family 和所有业务语义图标。Feature 页面只允许引用 `QingheIcons`，不允许写上游 codepoint。

### 3.2 兼容别名

为了机械、可审计地替换原项目中的 Material Icons，注册表提供部分旧名称别名，例如：

- `receipt_long_outlined -> transactions`
- `account_balance_wallet_outlined -> wallet`
- `data_exploration_rounded -> chartLine`
- `warning_amber_rounded -> warning`

这些别名只存在于代码层，不增加额外字体字形。

### 3.3 自定义分类目录

`QingheIconCatalog.categoryChoices` 暴露 170 个与财务、生活和收入分类相关的图标，不把分析、删除、导航等系统图标暴露给用户。

`lib/widgets/qinghe_icon_picker.dart` 提供：

- 名称、分组、旧 key 搜索；
- 选中状态；
- 无障碍语义；
- 旧 key 的稳定保存；
- 未知 key 回退到通用分类图标。

## 4. 许可与鸣谢

- 官网：https://phosphoricons.com
- 设计者：Tobias Fried、Helena Zhang
- 许可：MIT License
- Copyright (c) 2020-2024 Phosphor Icons

许可文本保存在 `licenses/PHOSPHOR_ICONS_LICENSE.txt`，第三方说明保存在 `THIRD_PARTY_NOTICES.md`。设置页“鸣谢与开源许可”同时展示来源、裁剪方式和许可。

## 5. 验收项

- `pubspec.yaml` 不含 `phosphoricons_flutter`。
- `lib/` 不存在直接 `Icons.*` 引用。
- 三套字体文件均在 pubspec 注册。
- 所有 `QingheIcons` 实际 codepoint 均存在于对应字体 cmap。
- 分类图标 key 唯一且均可解析。
- README 和设置页均出现 `https://phosphoricons.com`。
- 上游完整 ZIP、PNG 和 SVG 不进入最终交付包。
- Android 桌面启动图标保持青荷自身品牌方案。

## 维护工具

需要调整图标子集时，先修改 `lib/core/qinghe_icons.dart`，再执行：

```bash
python tool/fonts/build_phosphor_subset.py /path/to/phosphor-icons.zip
```

该工具只在维护阶段使用，不参与 Flutter/Gradle 构建，也不会增加用户环境依赖。
