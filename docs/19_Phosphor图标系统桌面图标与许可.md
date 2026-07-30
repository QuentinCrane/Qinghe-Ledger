# Phosphor 图标系统、精简内置与许可

## 1. 目标

青荷记账统一使用 Phosphor Icons 作为界面图标语言，同时避免把完整图标库或额外运行时依赖打入 APK。Android 桌面启动图标仍保持青荷品牌设计，与界面图标体系分离。

## 2. 来源

- 官方网站：https://phosphoricons.com
- 输入归档：用户提供的 `phosphor-icons(1).zip`
- 归档元数据版本：2.1
- 设计者：Tobias Fried、Helena Zhang
- 许可：MIT

## 3. 内置方式

工程不再依赖 `phosphoricons_flutter`。从 ZIP 中读取 Regular、Bold、Fill 的 `selection.json` 与 TTF，按照 `lib/core/qinghe_icons.dart` 实际引用的 codepoint 运行 `fontTools/pyftsubset`，生成：

- `assets/fonts/QinghePhosphor-Regular-subset.ttf`
- `assets/fonts/QinghePhosphor-Bold-subset.ttf`
- `assets/fonts/QinghePhosphor-Fill-subset.ttf`

`assets/fonts/ICON_SUBSET_MANIFEST.json` 记录每套字体实际包含的字形。完整上游字体和无关图标不进入工程交付包。

## 4. 代码边界

- `lib/core/qinghe_icons.dart`：唯一 IconData 注册表。
- `QingheIconCatalog.categoryChoices`：允许用户为自定义分类选择的精简目录。
- `lib/widgets/qinghe_icon_picker.dart`：带搜索、分组语义和无障碍标签的选择器。
- Feature 页面不得直接引用 `Icons.*` 或上游字体 codepoint。

## 5. 自定义分类

分类仍保存稳定字符串 key，例如 `restaurant`、`directions_bus`、`savings`。展示时由 `QingheIconCatalog.fromStoredName` 映射到内置 Phosphor glyph，因此兼容旧备份，不需要迁移分类数据。

## 6. 桌面图标

设置中的多套 Android 桌面图标是青荷记账自己的品牌资产。Phosphor 仅用于方案预览的小图标和应用界面，不作为青荷记账 Logo。

## 7. 许可与鸣谢

README、设置页“鸣谢与开源许可”、`THIRD_PARTY_NOTICES.md` 和 `licenses/PHOSPHOR_ICONS_LICENSE.txt` 均保留 Phosphor Icons 来源与 MIT 许可。

## 维护工具

需要调整图标子集时，先修改 `lib/core/qinghe_icons.dart`，再执行：

```bash
python tool/fonts/build_phosphor_subset.py /path/to/phosphor-icons.zip
```

该工具只在维护阶段使用，不参与 Flutter/Gradle 构建，也不会增加用户环境依赖。
