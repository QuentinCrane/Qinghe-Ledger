# 发布打包

`create_release.py` 从当前 Git 提交生成可重复核对的源码归档。

```bash
python tool/packaging/create_release.py
```

默认要求工作树干净，输出目录为：

```text
dist/releases/<version>-<short-commit>/
```

每次输出包含源码 ZIP、逐文件清单、SHA-256 清单和发布信息。脚本只读取
Git 已跟踪文件，并拒绝打包以下内容：

- `.git/`、`build/`、`.dart_tool/`、`android/.gradle/`、`dist/`
- `android/local.properties`、`android/key.properties`
- `*.jks`、`*.keystore`

`--allow-dirty` 只用于本地验证脚本，不应用于正式发布。
