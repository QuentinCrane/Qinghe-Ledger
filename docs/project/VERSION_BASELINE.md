# 版本基线与 Valora 对齐说明

## 已从 Valora 对齐的版本

| 项目 | 本工程 | 依据 |
|---|---:|---|
| Android minSdk | 24 | Valora Android 配置 |
| Gradle | 8.14 | Valora Gradle Wrapper |
| Android Gradle Plugin | 8.11.1 | Valora `settings.gradle` |
| Kotlin Gradle Plugin | 2.2.20 | Valora `settings.gradle` |
| JVM target | 17 | Valora 技术说明及 Android 配置 |
| liquid_glass_easy | 2.0.1 | Valora `pubspec.yaml` / lock |
| Phosphor Icons | 2.1 精简字体子集 | 用户提供图标归档；非 pub 依赖 |
| Dart pubspec 范围 | `>=3.3.0 <4.0.0` | Valora `pubspec.yaml` |
| 实际 lockfile 下限 | Dart `>=3.10.0-0` | Valora 当前 `pubspec.lock` |

## 为什么保留 Valora 的 lockfile

用户的目标是让本项目尽可能复用当前能够编译 Valora 的环境。因此本工程保留了 Valora 当前锁定的依赖解析结果，其中 `liquid_glass_easy` 精确为 `2.0.1`。

需要注意：Valora 的 `pubspec.yaml` 给出的是宽泛 Dart 范围，但它当前提交的 `pubspec.lock` 是在较新的 Dart/Flutter 上生成的，lockfile 标记 Dart 下限为 `3.10.0-0`。这意味着：

- 使用当前能成功编译 Valora 的 Flutter SDK，通常不需要额外切换；
- 若使用很旧的 Dart 3.3/Flutter 版本，pub 会重新解析或直接拒绝该 lockfile；
- 本项目没有凭空指定一个 Valora 仓库未明确声明的 Flutter 精确版本。

## Android 构建文件

```text
android/settings.gradle
  AGP 8.11.1
  Kotlin 2.2.20

android/gradle/wrapper/gradle-wrapper.properties
  Gradle 8.14

android/app/build.gradle
  minSdk 24
  Java 17
  Kotlin JVM 17
```

## 依赖策略

本重写版没有直接加入 Riverpod、Drift、Freezed、GoRouter 等大量依赖。原因不是否认这些库，而是当前交付优先级是：

1. 复用 Valora 已验证的环境；
2. 减少下载、代码生成器和 Android 插件冲突；
3. 先交付能够完整运行的本地账本闭环；
4. 将未来数据库升级封装在状态与存储边界之后。

当前除 Flutter SDK 自带库外，主运行依赖只有 `liquid_glass_easy 2.0.1`。Phosphor Icons 以本地字体资源形式内置，不参与 pub 依赖解析，因此不会增加新环境配置。

## 唯一修改基线

本版本严格以用户于 2026-07-23 上传的 `Qinghe-Ledger-Flutter.zip` 为唯一代码基线，未使用此前生成包覆盖源码。
