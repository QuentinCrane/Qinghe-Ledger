import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qinghe_ledger/core/qinghe_icons.dart';
import 'package:qinghe_ledger/features/analytics/analytics_charts.dart';
import 'package:qinghe_ledger/features/analytics/analytics_detail_page.dart';
import 'package:qinghe_ledger/features/analytics/domain/analytics_engine.dart';
import 'package:qinghe_ledger/models/entities.dart';
import 'package:qinghe_ledger/services/platform_storage.dart';
import 'package:qinghe_ledger/state/ledger_scope.dart';
import 'package:qinghe_ledger/state/ledger_store.dart';

class _MemoryStorage extends PlatformStorage {
  @override
  Future<String> read() async => '';

  @override
  Future<void> write(String data) async {}
}

LedgerEntry _expense({
  required String id,
  required String walletId,
  required String categoryId,
  required int amount,
  required DateTime date,
}) {
  return LedgerEntry(
    id: id,
    walletId: walletId,
    amount: amount,
    description: categoryId,
    date: date,
    createdAt: date,
    type: EntryType.expense,
    categoryId: categoryId,
  );
}

void main() {
  testWidgets('heatmap pages between months without overflow', (tester) async {
    final days = List.generate(62, (index) {
      final date = DateTime(2026, 1, 1).add(Duration(days: index));
      return HeatmapDay(
        date: date,
        expense: index * 100,
        income: 0,
        count: index.isEven ? 1 : 0,
      );
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 320,
            child: SpendingHeatmap(days: days),
          ),
        ),
      ),
    );

    expect(find.text('2026年3月'), findsOneWidget);
    await tester.tap(find.byTooltip('上个月'));
    await tester.pump();
    expect(find.text('2026年2月'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final width in [320.0, 360.0, 390.0, 412.0]) {
    testWidgets('category donut fills its card at ${width.toInt()}dp',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: width,
              child: const DonutBreakdownChart(
                items: [
                  CategoryAnalytics(
                    categoryId: 'other',
                    name: '其他支出',
                    amount: 50000,
                    previousAmount: 42000,
                    share: .5,
                    count: 5,
                    average: 10000,
                  ),
                  CategoryAnalytics(
                    categoryId: 'shopping',
                    name: '购物',
                    amount: 16000,
                    previousAmount: 14000,
                    share: .16,
                    count: 2,
                    average: 8000,
                  ),
                  CategoryAnalytics(
                    categoryId: 'food',
                    name: '餐饮',
                    amount: 13000,
                    previousAmount: 12000,
                    share: .13,
                    count: 3,
                    average: 4333,
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      final canvas = find.byKey(const ValueKey('category-donut-canvas'));
      final paint = tester.widget<CustomPaint>(canvas);
      expect(paint.size, Size.infinite);
      expect(
        tester.getSize(canvas).width,
        greaterThanOrEqualTo(width - 1),
      );
      expect(tester.takeException(), isNull);
    });
  }

  for (final width in [320.0, 390.0]) {
    testWidgets(
        'category detail matches ranked-card layout at ${width.toInt()}dp',
        (tester) async {
      await tester.binding.setSurfaceSize(Size(width, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final store = LedgerStore(_MemoryStorage());
      await store.initialize();
      final walletId = store.wallets.single.id;
      store.entries = [
        _expense(
          id: 'housing-current',
          walletId: walletId,
          categoryId: 'housing',
          amount: 232000,
          date: DateTime(2026, 7, 2),
        ),
        _expense(
          id: 'food-current',
          walletId: walletId,
          categoryId: 'food',
          amount: 304000,
          date: DateTime(2026, 7, 3),
        ),
        _expense(
          id: 'transport-current',
          walletId: walletId,
          categoryId: 'transport',
          amount: 134000,
          date: DateTime(2026, 7, 4),
        ),
        _expense(
          id: 'shopping-current',
          walletId: walletId,
          categoryId: 'shopping',
          amount: 107000,
          date: DateTime(2026, 7, 5),
        ),
        _expense(
          id: 'other-current',
          walletId: walletId,
          categoryId: 'other',
          amount: 117000,
          date: DateTime(2026, 7, 6),
        ),
        _expense(
          id: 'food-previous',
          walletId: walletId,
          categoryId: 'food',
          amount: 258000,
          date: DateTime(2026, 6, 3),
        ),
        _expense(
          id: 'housing-previous',
          walletId: walletId,
          categoryId: 'housing',
          amount: 232000,
          date: DateTime(2026, 6, 4),
        ),
      ];

      await tester.pumpWidget(
        LedgerScope(
          store: store,
          child: MaterialApp(
            home: AnalyticsDetailPage(
              kind: AnalyticsDetailKind.categories,
              period: AnalyticsPeriod.fromAnchor(
                AnalyticsPeriodKind.month,
                DateTime(2026, 7),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('分类结构'), findsOneWidget);
      expect(find.text('分类排行'), findsOneWidget);
      expect(find.text('金额 / 笔数'), findsOneWidget);
      expect(find.text('笔均金额'), findsOneWidget);
      expect(find.text('环比'), findsOneWidget);
      expect(find.text('查看相关流水'), findsOneWidget);
      expect(find.byKey(const ValueKey('category-rank-list')), findsOneWidget);
      expect(tester.takeException(), isNull);

      if (width == 390) {
        await tester.tap(find.text('查看相关流水'));
        await tester.pumpAndSettle();
        expect(find.text('餐饮相关流水'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    });
  }

  for (final width in [320.0, 360.0, 390.0, 412.0]) {
    testWidgets('money flow stays accessible at ${width.toInt()}dp',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: Size(width, 800),
              disableAnimations: true,
            ),
            child: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: AnimatedMoneyFlowChart(
                  inflow: 100000,
                  destinations: const [
                    MoneyFlowDestination(
                      label: '必要支出',
                      amount: 45000,
                      color: Colors.green,
                      icon: QingheIcons.receipt_long_outlined,
                    ),
                    MoneyFlowDestination(
                      label: '弹性消费',
                      amount: 35000,
                      color: Colors.orange,
                      icon: QingheIcons.shopping,
                    ),
                    MoneyFlowDestination(
                      label: '储蓄沉淀',
                      amount: 20000,
                      color: Colors.blue,
                      icon: QingheIcons.savings_outlined,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('必要支出'), findsOneWidget);
      expect(find.text('弹性消费'), findsOneWidget);
      expect(find.text('储蓄沉淀'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
