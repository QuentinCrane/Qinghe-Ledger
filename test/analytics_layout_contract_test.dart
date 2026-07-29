import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qinghe_ledger/core/qinghe_icons.dart';
import 'package:qinghe_ledger/features/analytics/analytics_charts.dart';

void main() {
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
