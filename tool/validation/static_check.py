#!/usr/bin/env python3
"""Offline structural checks for the Qinghe Flutter delivery.

This does not replace flutter analyze/test/build. It exists so the source bundle
can still be checked in an environment without Flutter or Android SDKs.
"""
from __future__ import annotations

import re
import sys
from pathlib import Path
import xml.etree.ElementTree as ET

import yaml

ROOT = Path(__file__).resolve().parents[2]
ERRORS: list[str] = []
WARNINGS: list[str] = []
CHECKS: list[str] = []


def ok(message: str) -> None:
    CHECKS.append(message)


def error(message: str) -> None:
    ERRORS.append(message)


def warn(message: str) -> None:
    WARNINGS.append(message)


def read_dart_tree(relative_path: str) -> str:
    """Read a Dart entrypoint together with any files split beneath its tree."""
    root = ROOT / relative_path
    return '\n'.join(
        path.read_text(encoding='utf-8')
        for path in sorted(root.rglob('*.dart'))
    )


def check_required_files() -> None:
    required = [
        'pubspec.yaml',
        'pubspec.lock',
        'lib/main.dart',
        'lib/app.dart',
        'lib/models/entities.dart',
        'lib/core/finance_calculations.dart',
        'lib/state/ledger_store.dart',
        'lib/features/analytics/domain/deep_dive_engine.dart',
        'lib/features/analytics/deep_dive_page.dart',
        'lib/features/analytics/analytics_detail_page.dart',
        'lib/features/reports/report_composer_page.dart',
        'lib/features/reports/report_detail_page.dart',
        'lib/features/reports/report_reveal_page.dart',
        'lib/features/settings/preferences_page.dart',
        'lib/features/settings/category_manager_page.dart',
        'lib/features/settings/data_health_page.dart',
        'android/settings.gradle',
        'android/app/build.gradle',
        'android/app/src/main/AndroidManifest.xml',
        'android/app/src/main/java/cn/quentincrane/qingheledger/MainActivity.java',
        'android/gradle/wrapper/gradle-wrapper.properties',
        'android/gradle/wrapper/gradle-wrapper.jar',
        'docs/11_原仓库功能逐项还原审计.md',
        'docs/12_原仓库字段与行为交叉引用.md',
        'docs/13_本机构建与发布验收清单.md',
        'docs/14_高级分析工作台与指标实现.md',
        'docs/15_报告中心生成对比与导出.md',
        'docs/16_设置数据健康与偏好系统.md',
        'docs/17_本次功能补全变更与验收.md',
        'docs/18_微信支付宝流水导入与对账.md',
        'docs/19_Phosphor图标系统桌面图标与许可.md',
        'docs/20_微信支付宝流水导入实施计划与验收报告.md',
        'docs/21_Phosphor内置图标迁移与验收.md',
        'docs/22_导入设置性能与备份优化.md',
        'docs/23_流水筛选分析跳转与纯色视觉重构.md',
        'docs/24_交互图表刷新与浮动导航修复.md',
        'docs/25_预算删除报告仪式与计算审计.md',
        'docs/audits/CALCULATION_AUDIT_REPORT.md',
        'docs/validation/legacy/ALIPAY_DIRECTION_VALIDATION.txt',
        'docs/validation/legacy/CALCULATION_AUDIT_VALIDATION.txt',
        'docs/26_支付宝收入方向修复与样例验收.md',
        'assets/fonts/QinghePhosphor-Regular-subset.ttf',
        'assets/fonts/QinghePhosphor-Bold-subset.ttf',
        'assets/fonts/QinghePhosphor-Fill-subset.ttf',
        'assets/fonts/ICON_SUBSET_MANIFEST.json',
        'licenses/PHOSPHOR_ICONS_LICENSE.txt',
        'docs/validation/legacy/STATEMENT_SAMPLE_VALIDATION.txt',
        'docs/validation/legacy/JAVA_SYNTAX_CHECK.txt',
        'tool/validation/validate_statement_samples.py',
        'tool/fonts/build_phosphor_subset.py',
        'docs/project/FEATURE_MATRIX.md',
        'docs/audits/SELF_CHECK_REPORT.md',
        'docs/audits/FINAL_VERIFICATION_REPORT.md',
        'docs/history/deliveries/legacy-root-package/DELIVERY_MANIFEST.md',
    ]
    missing = [path for path in required if not (ROOT / path).is_file()]
    if missing:
        error(f'Missing required files: {missing}')
    else:
        ok(f'Required project files present ({len(required)})')


def check_yaml() -> None:
    try:
        pubspec = yaml.safe_load((ROOT / 'pubspec.yaml').read_text(encoding='utf-8'))
    except Exception as exc:
        error(f'pubspec.yaml parse failed: {exc}')
        return
    if pubspec.get('name') != 'qinghe_ledger':
        error('pubspec package name is not qinghe_ledger')
    deps = pubspec.get('dependencies', {})
    if 'phosphoricons_flutter' in deps:
        error('phosphoricons_flutter must not be a runtime dependency')
    fonts = pubspec.get('flutter', {}).get('fonts', [])
    families = {item.get('family') for item in fonts}
    required_families = {'QinghePhosphorRegular', 'QinghePhosphorBold', 'QinghePhosphorFill'}
    if not required_families.issubset(families):
        error('Embedded Phosphor font families are not fully registered')
    if deps.get('liquid_glass_easy') != '2.0.1':
        error('liquid_glass_easy is not pinned to 2.0.1')
    sdk = pubspec.get('environment', {}).get('sdk', '')
    if sdk != '>=3.3.0 <4.0.0':
        warn(f'pubspec SDK range differs from Valora pubspec: {sdk}')
    ok('pubspec.yaml parsed and core dependency versions verified')


def check_lockfile() -> None:
    text = (ROOT / 'pubspec.lock').read_text(encoding='utf-8')
    if not re.search(r'liquid_glass_easy:\s+dependency: "direct main".*?version: "2\.0\.1"', text, re.S):
        error('pubspec.lock does not lock liquid_glass_easy 2.0.1')
    if 'dart: ">=3.10.0-0 <4.0.0"' not in text:
        warn('pubspec.lock Dart SDK marker differs from copied Valora baseline')
    else:
        ok('Valora-derived lockfile baseline verified')


def check_xml() -> None:
    xml_files = sorted((ROOT / 'android/app/src/main/res').rglob('*.xml'))
    xml_files.append(ROOT / 'android/app/src/main/AndroidManifest.xml')
    for path in xml_files:
        try:
            ET.parse(path)
        except Exception as exc:
            error(f'XML parse failed: {path.relative_to(ROOT)}: {exc}')
    if not ERRORS:
        ok(f'Android XML parsed successfully ({len(xml_files)} files)')


def check_android_versions() -> None:
    settings = (ROOT / 'android/settings.gradle').read_text(encoding='utf-8')
    app_gradle = (ROOT / 'android/app/build.gradle').read_text(encoding='utf-8')
    wrapper = (ROOT / 'android/gradle/wrapper/gradle-wrapper.properties').read_text(encoding='utf-8')
    expected = {
        'AGP 8.11.1': 'version "8.11.1"' in settings,
        'Kotlin 2.2.20': 'version "2.2.20"' in settings,
        'Gradle 8.14': 'gradle-8.14-all.zip' in wrapper,
        'minSdk 24': re.search(r'\bminSdk\s+24\b', app_gradle) is not None,
        'Java 17': 'JavaVersion.VERSION_17' in app_gradle,
        'Kotlin JVM 17': 'jvmTarget = "17"' in app_gradle,
        'app versionCode 191': re.search(r'\bversionCode\s+191\b', app_gradle) is not None,
        'app versionName 1.9.1': 'versionName "1.9.1"' in app_gradle,
    }
    for label, present in expected.items():
        if not present:
            error(f'Android version baseline missing: {label}')
    if all(expected.values()):
        ok('Android toolchain versions match the Valora baseline')


def scan_balanced_source(path: Path) -> None:
    text = path.read_text(encoding='utf-8')
    pairs = {')': '(', ']': '[', '}': '{'}
    stack: list[tuple[str, int, int]] = []
    quote: str | None = None
    triple: str | None = None
    escaped = False
    comment: str | None = None
    line = 1
    col = 0
    i = 0
    while i < len(text):
        char = text[i]
        two = text[i:i+2]
        three = text[i:i+3]
        if char == '\n':
            line += 1
            col = 0
        else:
            col += 1
        if comment == 'line':
            if char == '\n':
                comment = None
            i += 1
            continue
        if comment == 'block':
            if two == '*/':
                comment = None
                i += 2
            else:
                i += 1
            continue
        if triple:
            if three == triple:
                triple = None
                i += 3
            else:
                i += 1
            continue
        if quote:
            if escaped:
                escaped = False
            elif char == '\\':
                escaped = True
            elif char == quote:
                quote = None
            i += 1
            continue
        if two == '//':
            comment = 'line'
            i += 2
            continue
        if two == '/*':
            comment = 'block'
            i += 2
            continue
        if three in ("'''", '"""'):
            triple = three
            i += 3
            continue
        if char in "'\"":
            quote = char
            i += 1
            continue
        if char in '([{':
            stack.append((char, line, col))
        elif char in ')]}':
            if not stack or stack[-1][0] != pairs[char]:
                error(f'Unbalanced delimiter in {path.relative_to(ROOT)} at {line}:{col}')
                return
            stack.pop()
        i += 1
    if stack or quote or triple or comment == 'block':
        error(f'Unclosed source construct in {path.relative_to(ROOT)}')


def check_source_structure() -> None:
    dart_files = sorted((ROOT / 'lib').rglob('*.dart')) + sorted((ROOT / 'test').rglob('*.dart'))
    java_files = sorted((ROOT / 'android').rglob('*.java'))
    for path in dart_files + java_files:
        scan_balanced_source(path)
    if not any('delimiter' in item or 'Unclosed' in item for item in ERRORS):
        ok(f'Dart/Java delimiter and string scan passed ({len(dart_files)} Dart, {len(java_files)} Java)')


def check_relative_imports() -> None:
    unresolved: list[str] = []
    for path in (ROOT / 'lib').rglob('*.dart'):
        text = path.read_text(encoding='utf-8')
        for raw in re.findall(r"(?:import|export|part)\s+['\"]([^'\"]+)['\"]", text):
            if raw.startswith(('dart:', 'package:')):
                continue
            target = (path.parent / raw).resolve()
            if not target.exists():
                unresolved.append(f'{path.relative_to(ROOT)} -> {raw}')
    if unresolved:
        error(f'Unresolved relative Dart imports: {unresolved}')
    else:
        ok('All relative Dart imports resolve')


def check_android_resources() -> None:
    manifest = (ROOT / 'android/app/src/main/AndroidManifest.xml').read_text(encoding='utf-8')
    if 'android:allowBackup="false"' not in manifest:
        error('Android automatic backup is not disabled')
    if '<uses-permission android:name="android.permission.INTERNET"' in manifest:
        error('Unexpected INTERNET permission found')
    for density in ['mdpi', 'hdpi', 'xhdpi', 'xxhdpi', 'xxxhdpi']:
        icon = ROOT / f'android/app/src/main/res/mipmap-{density}/ic_launcher.png'
        if not icon.is_file() or icon.stat().st_size == 0:
            error(f'Missing launcher icon: {icon.relative_to(ROOT)}')
    if not any(item.startswith('Missing launcher') for item in ERRORS):
        ok('Launcher resources and privacy manifest settings verified')


def check_business_markers() -> None:
    store = (ROOT / 'lib/state/ledger_store.dart').read_text(encoding='utf-8')
    entities = read_dart_tree('lib/models')
    main_activity = (ROOT / 'android/app/src/main/java/cn/quentincrane/qingheledger/MainActivity.java').read_text(encoding='utf-8')
    widget = (ROOT / 'android/app/src/main/java/cn/quentincrane/qingheledger/QingheSummaryWidget.java').read_text(encoding='utf-8')
    platform_storage = (ROOT / 'lib/services/platform_storage.dart').read_text(encoding='utf-8')
    deep_dive = (ROOT / 'lib/features/analytics/domain/deep_dive_engine.dart').read_text(encoding='utf-8')
    report_detail = (ROOT / 'lib/features/reports/report_detail_page.dart').read_text(encoding='utf-8')
    report_reveal = (ROOT / 'lib/features/reports/report_reveal_page.dart').read_text(encoding='utf-8')
    finance = (ROOT / 'lib/core/finance_calculations.dart').read_text(encoding='utf-8')
    import_page = (ROOT / 'lib/features/import/statement_import_page.dart').read_text(encoding='utf-8')
    statement_parser = (ROOT / 'lib/features/import/statement_parser.dart').read_text(encoding='utf-8')
    markers = [
        ('integer-cent money', 'moneyFromStoredValue' in entities),
        ('wallet rollback', '_applyBaseEntry(old, multiplier: -1)' in store),
        ('reimbursement rollback', '_applyReimbursement(old, multiplier: -1)' in store),
        ('legacy schema import', "final schema = (root['schemaVersion']" in store),
        ('schema v6 export', "'schemaVersion': 6" in store),
        ('reference repair', '_repairImportedReferences()' in store),
        ('budget period filtering', '!entry.date.isBefore(budget.start)' in store and '!entry.date.isAfter(budget.end)' in store),
        ('budget item editing', 'Future<void> updateBudgetItem' in store and 'BudgetItem copyWith' in entities),
        ('full local preferences', all(key in store for key in ('themeIntensity', 'layoutDensity', 'privacyMode', 'darkStartTime', 'profileTags'))),
        ('atomic native file', 'qinghe_ledger.tmp' in main_activity and 'getFD().sync()' in main_activity),
        ('native widget refresh', 'QingheSummaryWidget.updateAll(this)' in main_activity and 'class QingheSummaryWidget' in widget),
        ('original category ids', all(f"id: '{item}'" in store for item in (
            'food', 'transport', 'shopping', 'entertainment', 'education',
            'medical', 'clothing', 'housing', 'other', 'salary', 'bonus',
            'investment', 'part_time', 'gift', 'other_income',
        ))),
        ('legacy category aliases', all(item in store for item in (
            "'study': 'education'", "'health': 'medical'",
            "'other-expense': 'other'", "'other-income': 'other_income'",
        ))),
        ('custom category editing', 'Future<bool> updateCategory' in store),
        ('legacy metadata round trip', all(item in entities for item in (
            "'user_id': userId", "'created_at': createdAt?.toIso8601String()",
        ))),
        ('deep dive analysis', all(item in deep_dive for item in (
            '_recurringPatterns', '_outliers', '_reimbursementAging', '_budgetRisks', '_dataQuality',
        ))),
        ('generic markdown export', 'exportText' in platform_storage and 'exportDocument' in main_activity and '_saveMarkdown' in report_detail),
        ('statement platform parser', 'IMPORT_STATEMENT_REQUEST' in main_activity and 'GB18030' in main_activity and 'parseXlsx' in main_activity),
        ('statement schema metadata', all(item in entities for item in ('external_id', 'import_batch_id', 'exclude_from_analytics', 'is_refund'))),
        ('statement import workflow', (ROOT / 'lib/features/import/statement_import_page.dart').is_file()),
        ('statement download guides', all(item in import_page for item in (
            '服务', '钱包', '下载账单', '用于个人对账',
            '开具交易流水证明', '附加平台标签', '整批统一标签',
        ))),
        ('statement refund and Alipay income semantics', all(item in statement_parser for item in ('_isAlipayRefund', '_isAlipayInvestmentIncome', "rawDirection == '支出'")) and "entry.isRefund" in store),
        ('statement source analytics', 'sourceIds' in deep_dive and '_sourceDistribution(scoped' in deep_dive and 'sourceData' in store),
        ('same-source refund deduction', 'final reimbursement = <String, int>{};' in deep_dive and 'final refund = <String, int>{};' in deep_dive and 'gross - deducted' in deep_dive),
        ('report refund separation', 'expenseReimbursementAmount' in store and 'refundAmount' in store and '报销/退款扣回' in report_detail),
        ('canonical financial calculations', all(item in finance for item in ('totalRecovery', 'netExpense', 'cashFlow', 'budgetPace', 'FinancialHealthResult'))),
        ('safe budget deletion', 'Future<BudgetDeleteImpact> deleteBudget' in store and 'clearBudgetId' in store and 'deleteSettlements' in store),
        ('ceremonial report reveal', all(item in report_reveal for item in ('开启本期回顾', '本期最终结果', '你的本期关键词', '报告已生成', '保存纪念卡'))),
        ('Alipay historical direction repair', 'repairAlipayInvestmentIncomeDirections' in store and 'alipayInvestmentIncomeRepairCount' in store),
        ('import skipped and duplicate counters are disjoint', 'final skipped = preSkippedCount;' in store),
        ('excluded entries do not consume budgets', store.count('!entry.excludeFromAnalytics') >= 5),
        ('Phosphor icon facade', (ROOT / 'lib/core/qinghe_icons.dart').is_file()),
        ('embedded icon picker', (ROOT / 'lib/widgets/qinghe_icon_picker.dart').is_file()),
        ('launcher icon switching', 'setLauncherIcon' in main_activity and 'activity-alias' in (ROOT / 'android/app/src/main/AndroidManifest.xml').read_text(encoding='utf-8')),
    ]
    for label, present in markers:
        if not present:
            error(f'Business safety marker missing: {label}')
    if all(value for _, value in markers):
        ok('Core money, rollback, import and atomic-write safety markers present')


def check_feature_files() -> None:
    expected = [
        'features/home/home_page.dart',
        'features/transactions/transactions_page.dart',
        'features/transactions/entry_editor.dart',
        'features/wallets/wallets_page.dart',
        'features/budgets/budgets_page.dart',
        'features/budgets/budget_templates_page.dart',
        'features/budgets/budget_settlement_page.dart',
        'features/calendar/calendar_page.dart',
        'features/goals/goals_page.dart',
        'features/analytics/analytics_page.dart',
        'features/analytics/domain/deep_dive_engine.dart',
        'features/analytics/deep_dive_page.dart',
        'features/analytics/analytics_detail_page.dart',
        'features/reports/report_composer_page.dart',
        'features/reports/report_detail_page.dart',
        'features/reports/report_reveal_page.dart',
        'features/reports/reports_page.dart',
        'features/settings/settings_page.dart',
        'features/settings/settings_hubs.dart',
        'features/settings/preferences_page.dart',
        'features/settings/category_manager_page.dart',
        'features/settings/data_health_page.dart',
        'features/settings/about_page.dart',
        'features/settings/app_icon_page.dart',
        'features/settings/acknowledgements_page.dart',
        'features/import/statement_import_page.dart',
        'features/import/statement_parser.dart',
        'features/import/statement_import_service.dart',
        'widgets/qinghe_icon_picker.dart',
    ]
    missing = [item for item in expected if not (ROOT / 'lib' / item).is_file()]
    if missing:
        error(f'Missing feature files: {missing}')
    else:
        ok(f'Major Qinghe feature pages present ({len(expected)})')


def check_for_placeholders() -> None:
    hits: list[str] = []
    patterns = ('TODO', 'FIXME', 'UnimplementedError', 'throw UnsupportedError')
    for path in list((ROOT / 'lib').rglob('*.dart')) + list((ROOT / 'android').rglob('*.java')):
        text = path.read_text(encoding='utf-8')
        for marker in patterns:
            if marker in text:
                hits.append(f'{path.relative_to(ROOT)}: {marker}')
    if hits:
        warn(f'Placeholder markers found: {hits}')
    else:
        ok('No TODO/FIXME/unimplemented placeholders in runtime source')



def check_embedded_icons() -> None:
    import json
    pubspec = (ROOT / 'pubspec.yaml').read_text(encoding='utf-8')
    if 'phosphoricons_flutter' in pubspec:
        error('Runtime Phosphor package reference remains in pubspec')
    direct_material: list[str] = []
    package_refs: list[str] = []
    for path in (ROOT / 'lib').rglob('*.dart'):
        text = path.read_text(encoding='utf-8')
        if re.search(r'(?<!Qinghe)Icons\.[A-Za-z0-9_]+', text):
            direct_material.append(str(path.relative_to(ROOT)))
        if 'phosphoricons_flutter' in text:
            package_refs.append(str(path.relative_to(ROOT)))
    if direct_material:
        error(f'Direct Material icon references remain: {direct_material}')
    if package_refs:
        error(f'Runtime third-party icon package imports remain: {package_refs}')
    manifest_path = ROOT / 'assets/fonts/ICON_SUBSET_MANIFEST.json'
    try:
        manifest = json.loads(manifest_path.read_text(encoding='utf-8'))
    except Exception as exc:
        error(f'Icon subset manifest parse failed: {exc}')
        return
    counts = {name: data.get('glyphCount', 0) for name, data in manifest.get('families', {}).items()}
    if set(counts) != {'regular', 'bold', 'fill'} or any(value <= 0 for value in counts.values()):
        error(f'Icon subset family manifest is incomplete: {counts}')
    if sum(counts.values()) > 280:
        error(f'Icon subset unexpectedly large: {sum(counts.values())} glyphs')
    readme = (ROOT / 'README.md').read_text(encoding='utf-8')
    settings = (ROOT / 'lib/features/settings/acknowledgements_page.dart').read_text(encoding='utf-8')
    if 'https://phosphoricons.com' not in readme or 'phosphoricons.com' not in settings:
        error('Phosphor acknowledgement is missing from README or settings')
    if not direct_material and not package_refs and not ERRORS:
        ok(f'Embedded Phosphor subset verified ({sum(counts.values())} glyphs; no Material icon references)')


def check_v17_interaction_and_visuals() -> None:
    transactions = (ROOT / 'lib/features/transactions/transactions_page.dart').read_text(encoding='utf-8')
    import_page = (ROOT / 'lib/features/import/statement_import_page.dart').read_text(encoding='utf-8')
    analytics = read_dart_tree('lib/features/analytics')
    detail = analytics
    deep_dive = analytics
    category = (ROOT / 'lib/features/settings/category_manager_page.dart').read_text(encoding='utf-8')
    runtime = '\n'.join(path.read_text(encoding='utf-8') for path in (ROOT / 'lib').rglob('*.dart'))
    required = {
        'amount filter': all(item in transactions for item in ('minimumAmount', 'maximumAmount', '_showAmountFilter')),
        'filter launch row': all(item in transactions for item in ("label: '类型'", "label: '来源'", "label: '金额'", "label: '分类'", "label: '标签'")),
        'single transaction import entry': '_ImportEntryBar' not in transactions and 'StatementSource.auto' in transactions and '导入微信或支付宝流水' in transactions,
        'import quick ranges': all(item in import_page for item in ('最近 1 个月', '最近 3 个月', '最近 6 个月', '本年度')),
        'fixed visible import guide': 'ExpansionTile' not in import_page[import_page.index('class _GuideCard'):import_page.index('class _FileSummary')],
        'targeted analytics details': 'enum AnalyticsDetailKind' in detail and analytics.count('AnalyticsDetailKind.') >= 12,
        'collapsed deep-dive filter': 'ExpansionTile' in deep_dive and '分析范围与口径' in deep_dive,
        'tag pagination': '_tagPageSize = 18' in category and 'tagPageCount' in category,
        'rounded select fields': 'class QingheSelectField' in runtime and 'showQingheFormSheet' in runtime,
        'wallet and budget item icons': all(item in runtime for item in ('showQingheIconPickerSheet', '选择钱包图标', '选择预算小项图标')),
        'manual ledger refresh': all(item in runtime for item in ('refreshFromDisk', 'rebuildDerivedData', '手动刷新账本')),
        'floating bottom navigation': 'extendBody: true' in (ROOT / 'lib/features/shell.dart').read_text(encoding='utf-8') and 'BorderRadius.circular(28)' in (ROOT / 'lib/features/shell.dart').read_text(encoding='utf-8'),
        'analytics date picker': '_pickAnchor' in analytics and 'showDatePicker' in analytics,
        'robust advanced charts': all(item in runtime for item in ('RankedAmountBarChart', 'DailySpendingBarChart', 'CashFlowColumnChart')),
        'no decorative gradients': not any(item in runtime for item in ('LinearGradient(', 'RadialGradient(', 'SweepGradient(')),
    }
    for label, present in required.items():
        if not present:
            error(f'1.8 interaction/visual marker missing: {label}')
    if all(required.values()):
        ok('1.8 rounded selectors, refresh, targeted analytics, robust charts and floating navigation verified')


def check_documentation_consistency() -> None:
    matrix = (ROOT / 'docs/project/FEATURE_MATRIX.md').read_text(encoding='utf-8')
    audit = (ROOT / 'docs/11_原仓库功能逐项还原审计.md').read_text(encoding='utf-8')
    field_matrix = (ROOT / 'docs/12_原仓库字段与行为交叉引用.md').read_text(encoding='utf-8')
    migration = (ROOT / 'docs/07_备份恢复与Schema迁移.md').read_text(encoding='utf-8')
    detailed = '\n'.join((ROOT / 'docs' / name).read_text(encoding='utf-8') for name in (
        '14_高级分析工作台与指标实现.md',
        '15_报告中心生成对比与导出.md',
        '16_设置数据健康与偏好系统.md',
        '17_本次功能补全变更与验收.md',
        '18_微信支付宝流水导入与对账.md',
        '19_Phosphor图标系统桌面图标与许可.md',
        '20_微信支付宝流水导入实施计划与验收报告.md',
        '21_Phosphor内置图标迁移与验收.md',
        '22_导入设置性能与备份优化.md',
        '23_流水筛选分析跳转与纯色视觉重构.md',
        '24_交互图表刷新与浮动导航修复.md',
        '25_预算删除报告仪式与计算审计.md',
        '26_支付宝收入方向修复与样例验收.md',
    ))
    required_terms = [
        '预算模板', '预算结算', 'WidgetUpdater', 'Supabase',
        '主动移除', 'Schema v6', '多钱包', '预算期',
        'education', 'medical', 'clothing', 'investment', 'part_time',
        'gift', 'other_income', 'user_id', 'created_at',
        '预算安全删除', '实际现金流', '平台退款', '健康分',
    ]
    combined = matrix + audit + field_matrix + detailed
    missing = [term for term in required_terms if term not in combined]
    if '"schemaVersion": 2' in migration or '当前 Schema v4' in migration:
        error('Migration document still presents an obsolete schema as the current export')
    if '"schemaVersion": 6' not in migration or '当前 Schema v6' not in migration:
        error('Migration document does not present Schema v6 as the current export')
    if missing:
        error(f'Documentation audit misses required terms: {missing}')
    else:
        ok('Feature matrix and original-repository audit cover restored, removed and bounded capabilities')


def check_test_coverage_markers() -> None:
    tests = '\n'.join(
        path.read_text(encoding='utf-8') for path in sorted((ROOT / 'test').glob('*.dart'))
    )
    markers = [
        'exact wallet rollback',
        'budget usage only counts entries inside its own period',
        'schema v6 preserves local profile tags and full theme preferences',
        'budget settlement freezes gross reimbursement net and category',
        'computes cash flow, reimbursement, categories and budget forecast',
        'import removes orphan budget items before repairing entry references',
        'legacy category ids, aliases and template references stay canonical',
        'legacy metadata survives import and schema v6 export',
        'custom category can be renamed but default category cannot',
        'filters by wallet category and tag while keeping reimbursement aging',
        'detects recurring descriptions, outliers and budget risk',
        'report snapshot stores detailed trend, note, sections and recommendations',
        'statement import records preview skips and undo restores wallet exactly',
        'editing imported entry with copyWith keeps source metadata and balance policy',
        'treats Alipay neutral refund as refund income',
        'treats Alipay balance-fund yield as investment income',
        'keeps Alipay balance transfer neutral instead of expense',
        'explicit Alipay income always remains income',
        'expense text containing refund wording stays expense',
        'report treats imported platform refund as deduction not ordinary income',
        'source distribution deducts platform refunds in net mode',
        'keeps excess prior-period refund in actual cash flow',
        'budget pace uses inclusive natural days and stops after period end',
        'deleting budget detaches entries and keeps financial history intact',
        'report preserves excess platform refund as positive cash movement',
        'cash flow preserves refund above current-period expense',
        'live analytics, deep dive and report share canonical period totals',
        'repair only converts Alipay investment yield and preserves wallet',
        'excluded neutral entries never consume a budget',
        'import batch keeps skipped and duplicate counters disjoint',
    ]
    missing = [marker for marker in markers if marker not in tests]
    if missing:
        error(f'Test coverage markers missing: {missing}')
    else:
        ok('Source tests cover rollback, period filtering, schema preferences, settlement and analytics')


def check_report_references() -> None:
    readme = (ROOT / 'README.md').read_text(encoding='utf-8')
    required = [
        'docs/audits/SELF_CHECK_REPORT.md',
        'docs/audits/FINAL_VERIFICATION_REPORT.md',
    ]
    missing = [name for name in required if name not in readme or not (ROOT / name).is_file()]
    if missing:
        error(f'README report references are missing or unresolved: {missing}')
    else:
        ok('README final report references resolve to real files')


def main() -> int:
    check_required_files()
    check_yaml()
    check_lockfile()
    check_xml()
    check_android_versions()
    check_source_structure()
    check_relative_imports()
    check_android_resources()
    check_business_markers()
    check_feature_files()
    check_embedded_icons()
    check_v17_interaction_and_visuals()
    check_documentation_consistency()
    check_test_coverage_markers()
    check_for_placeholders()
    check_report_references()

    print('Qinghe offline static check')
    print('=' * 32)
    for item in CHECKS:
        print(f'[PASS] {item}')
    for item in WARNINGS:
        print(f'[WARN] {item}')
    for item in ERRORS:
        print(f'[FAIL] {item}')
    print('-' * 32)
    print(f'passes={len(CHECKS)} warnings={len(WARNINGS)} failures={len(ERRORS)}')
    return 1 if ERRORS else 0


if __name__ == '__main__':
    sys.exit(main())
