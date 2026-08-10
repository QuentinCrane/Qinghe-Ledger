# Android 构建环境与 Valora 版本对齐

## 1. 对齐目标

用户已经能在本地编译 Valora，因此本工程尽量沿用 Valora 当前仓库中的版本和构建习惯，减少重新配置 JDK、Gradle、Android SDK 与 Flutter 插件的概率。

参考：

- Valora：<https://github.com/QuentinCrane/Valora>
- Valora `pubspec.yaml`：<https://github.com/QuentinCrane/Valora/blob/main/pubspec.yaml>
- Valora Android 配置：<https://github.com/QuentinCrane/Valora/tree/main/android>
- Valora 技术指南：<https://github.com/QuentinCrane/Valora/blob/main/docs/guides/TECHNICAL_GUIDE.md>

## 2. 当前版本矩阵

| 项目 | 青荷重写版 | 对齐依据 |
|---|---:|---|
| Dart 声明范围 | `>=3.3.0 <4.0.0` | Valora `pubspec.yaml` |
| 当前 lockfile Dart 下限 | `>=3.10.0-0` | Valora 当前 `pubspec.lock` |
| 最低 Android | API 24 / Android 7.0 | Valora README/Android 配置 |
| Gradle | 8.14 | Valora wrapper |
| Android Gradle Plugin | 8.11.1 | Valora settings |
| Kotlin Plugin | 2.2.20 | Valora settings |
| Java/Kotlin target | 17 | Valora 配置 |
| Liquid Glass | `liquid_glass_easy 2.0.1` | Valora pubspec |

## 3. 为什么 pubspec 与 lockfile 下限不同

`pubspec.yaml` 表示项目允许的宽泛范围；`pubspec.lock` 表示当前一次实际解析结果。Valora 的当前 lockfile 由较新的 Flutter/Dart 生成，因此 lockfile 的 SDK 下限比 pubspec 更高。

实际含义：

- 能按当前 lockfile 编译 Valora 的 SDK，通常也能直接解析本工程；
- 如果只安装了非常旧的 Dart 3.3 对应 Flutter，当前 lockfile 可能无法使用；
- 本工程没有凭空指定一个 Valora 未声明的精确 Flutter 版本；
- 最稳妥方式是直接使用当前编译 Valora 的同一个 Flutter SDK。

## 4. 本机构建前检查

```bash
flutter --version
flutter doctor -v
java -version
```

建议确认：

- `flutter doctor` 的 Android toolchain 无错误；
- JDK 为 17；
- `android/local.properties` 中 Flutter SDK 路径正确；
- Android SDK 已安装当前 Flutter 所需 compileSdk；
- `android/gradlew` 在 Linux/macOS 有执行权限。

## 5. Debug 构建

Windows：

```bat
tool\build\verify_and_build_android.bat
```

Linux/macOS：

```bash
chmod +x tool/build/verify_and_build_android.sh android/gradlew
./tool/build/verify_and_build_android.sh
```

脚本执行：

```bash
flutter pub get
dart format --set-exit-if-changed .
flutter analyze
flutter test
flutter build apk --debug
```

输出：

```text
build/app/outputs/flutter-apk/app-debug.apk
```

## 6. Release 构建

本地性能测试：

```bash
flutter build apk --release
```

没有 `key.properties` 时工程回退 Debug 签名，仅适合本机安装测试。正式发布：

1. 创建 keystore；
2. 复制 `android/key.properties.example`；
3. 填写本地路径和口令；
4. 不提交 keystore、`key.properties`、`local.properties`；
5. 使用 CI Secret 管理发布密钥。

## 7. Android 权限与隐私

主 Manifest：

- 不申请 `INTERNET`；
- 不申请传统外部存储权限；
- 使用 SAF 导入导出；
- `allowBackup=false`；
- 数据默认在应用私有目录。

Debug/Profile Manifest 可为 Flutter 调试工具单独申请网络权限，Release 主 Manifest 不包含。

## 8. 常见构建问题

### 8.1 `flutter.sdk not set`

执行 `flutter pub get`，或创建：

```properties
# android/local.properties
flutter.sdk=C:\\path\\to\\flutter
sdk.dir=C:\\Users\\you\\AppData\\Local\\Android\\Sdk
```

### 8.2 JDK 版本错误

确保 Android Studio Gradle JDK 与命令行 `JAVA_HOME` 都指向 JDK 17。

### 8.3 Gradle 下载慢

优先复用编译 Valora 后已有的 Gradle 缓存。不要随意把 wrapper 降级，否则可能与 AGP 8.11.1 不兼容。

### 8.4 `liquid_glass_easy` API 或编译错误

先确认 Valora 在同一 SDK 下能编译；然后删除青荷工程的 `.dart_tool` 与 `build`，重新 `flutter pub get`。不要先升级该依赖。

### 8.5 Release shrink 问题

Debug 成功、Release 失败时：

- 查看 R8/ProGuard 日志；
- 暂时将 `minifyEnabled false` 定位问题；
- 修复规则后再恢复压缩；
- 不建议长期关闭 shrinkResources。

## 9. 版本升级纪律

- Flutter、AGP、Gradle、Kotlin 不要同时升级；
- 先在独立分支升级一个层级；
- 每次升级都执行 analyze、test、debug/release build；
- 保留能够编译 Valora 和 Qinghe 的版本记录；
- 任何 lockfile 变化必须进入代码审查。
