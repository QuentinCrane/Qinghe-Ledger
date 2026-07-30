# 字体维护

使用上游 Phosphor Icons ZIP 重建应用实际使用的字体子集：

```bash
python tool/fonts/build_phosphor_subset.py /path/to/phosphor-icons.zip
```

脚本会更新 `assets/fonts/`、字体子集清单和对应许可证文件。
