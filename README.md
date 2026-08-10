<p align="center">
  <img src="./android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png" width="104" alt="Qinghe Ledger app icon">
</p>

<h1 align="center">Qinghe Ledger</h1>

<p align="center">Local-first personal finance for Android, rebuilt with Flutter</p>

<p align="center">
  <img alt="Android" src="https://img.shields.io/badge/platform-Android-3DDC84?logo=android&logoColor=white">
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-stable-02569B?logo=flutter&logoColor=white">
  <img alt="Version" src="https://img.shields.io/badge/version-1.9.1-2E8B70">
  <img alt="Local First" src="https://img.shields.io/badge/privacy-local--first-111827">
  <img alt="License" src="https://img.shields.io/badge/license-Apache--2.0-blue">
</p>

<p align="center">
  <a href="README.md">English</a> · <a href="README.zh-CN.md">中文</a>
</p>

## Overview

Qinghe Ledger is an Android-first, offline-first personal finance app. It keeps
the ledger in the app's private storage, requires no account, and provides
local import, budgeting, analytics, reporting, backup, and maintenance tools.

This Flutter implementation now lives on the repository's
[`main`](https://github.com/QuentinCrane/Qinghe-Ledger/tree/main) branch. The
original Vue-based application remains preserved on
[`legacy-vue`](https://github.com/QuentinCrane/Qinghe-Ledger/tree/legacy-vue).

### What it covers

- Fast income and expense entry with categories, tags, wallets, and defaults.
- Transaction search, filtering, editing, deletion, and calendar views.
- Monthly or custom-period budgets, templates, settlement, archives, and
  reimbursement-aware budget consumption.
- Savings goals, wallet management, and balance-linked transaction updates.
- Trend, category, cash-flow, heatmap, budget, reimbursement, goal, and
  diagnostic analytics.
- Monthly, quarterly, yearly, and custom reports with snapshots, comparison,
  notes, and Markdown export.
- Local profile, theme, privacy mode, reduced motion, data health, and repair
  tools.
- Full JSON/Qinghe backup and restore through Android's system file picker.
- Android home-screen summary widget.

### Statement import

Qinghe Ledger imports personal statements exported by WeChat Pay and Alipay.
Import review supports wallet selection, categories, tags, date ranges,
duplicate handling, neutral entries, and batch rollback.

- WeChat's current personal reconciliation export is typically an `.xlsx`
  workbook.
- Alipay's current personal reconciliation export is typically a GB18030
  encoded `.csv` file.
- Parsing and categorization run entirely on the device.
- Statement samples may contain names, accounts, merchants, and order IDs.
  Never attach a real statement to a public issue.

See [statement import and reconciliation](docs/18_微信支付宝流水导入与对账.md)
for the exact rules.

### Privacy and accounting boundaries

- No account, advertising, subscription, cloud sync, or remote authorization.
- The release manifest does not request network access.
- Ledger amounts are stored as integer cents, never floating-point balances.
- Wallet reversals and balance updates are centralized in `LedgerStore`;
  presentation code must not edit balances directly.
- Android auto-backup is disabled so private ledger data is not uploaded by
  the operating system by default.
- Import and export use Android's Storage Access Framework without broad
  storage permission.

## Download and build

Published packages and release notes are available from
[GitHub Releases](https://github.com/QuentinCrane/Qinghe-Ledger/releases).

### Requirements

- Flutter stable with Dart 3.3 or newer
- JDK 17
- Android SDK
- Android 7.0 / API 24 or newer for the installed app

### Debug APK

```bash
git clone https://github.com/QuentinCrane/Qinghe-Ledger.git
cd Qinghe-Ledger
flutter pub get
flutter build apk --debug
```

The APK is written to:

```text
build/app/outputs/flutter-apk/app-debug.apk
```

The scripts under [`tool/build/`](tool/build/) run formatting checks, analysis,
tests, and a Debug APK build as one strict local verification flow.

### Release signing

Without `android/key.properties`, a local release build falls back to the
debug signing configuration for performance testing. For distributable builds:

1. Copy `android/key.properties.example` to `android/key.properties`.
2. Fill in your local keystore path and credentials.
3. Keep the properties file, keystore, and passwords outside Git.
4. Run `flutter build apk --release`.

To create a source archive from Git-tracked files:

```bash
python tool/packaging/create_release.py
```

## Project layout

```text
.
├── .github/                Issue and pull-request templates
├── android/                Android host, widget, icons, and signing examples
├── assets/                 App icon choices and embedded icon font subsets
├── docs/                   Architecture, accounting rules, audits, and history
├── lib/
│   ├── core/               Theme, motion, finance calculations, and utilities
│   ├── features/           Product features grouped by user workflow
│   ├── models/             Ledger entities and compatibility decoding
│   ├── services/           Android platform and file-service bridges
│   ├── state/              LedgerStore and application state
│   └── widgets/            Shared Qinghe UI components
├── licenses/               Third-party license texts
├── test/                   Unit, parser, calculation, and layout tests
├── tool/                   Build, validation, font, and packaging tools
├── CHANGELOG.md
└── pubspec.yaml
```

Start with the [documentation index](docs/README.md). Important references:

- [Architecture and module boundaries](docs/01_系统架构与模块边界.md)
- [Accounting model and invariants](docs/02_数据模型与账务不变量.md)
- [Backup, restore, and schema migration](docs/07_备份恢复与Schema迁移.md)
- [Feature matrix](docs/project/FEATURE_MATRIX.md)
- [Calculation audit](docs/audits/CALCULATION_AUDIT_REPORT.md)
- [Changelog](CHANGELOG.md)

## Contributing and security

Read [CONTRIBUTING.md](CONTRIBUTING.md) before changing accounting, import,
privacy, or storage behavior. Please report sensitive issues through the
process in [SECURITY.md](SECURITY.md), not through a public issue containing
real statements or backups.

## License

Qinghe Ledger is licensed under the [Apache License 2.0](LICENSE). Third-party
attributions are recorded in [NOTICE](NOTICE),
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md), and [`licenses/`](licenses/).
