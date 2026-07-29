import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qinghe_ledger/features/analytics/analytics_ui_components.dart';

void main() {
  testWidgets('analytics visual primitives render and keep actions available',
      (tester) async {
    var selected = '总览';
    var openedConclusion = false;

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: StatefulBuilder(
            builder: (context, setState) => Scaffold(
              body: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  AnalyticsSurfaceCard(
                    child: const Text('卡片表面'),
                  ),
                  const SizedBox(height: 12),
                  AnalyticsSegmentedControl(
                    options: [
                      AnalyticsSegmentOption(
                        label: '总览',
                        selected: selected == '总览',
                        onTap: () => setState(() => selected = '总览'),
                      ),
                      AnalyticsSegmentOption(
                        label: '趋势',
                        selected: selected == '趋势',
                        onTap: () => setState(() => selected = '趋势'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const AnalyticsLegendItem(
                    label: '收入',
                    color: Colors.blue,
                    value: '¥1,200',
                  ),
                  const SizedBox(height: 12),
                  const AnalyticsValueRow(
                    label: '日均支出',
                    value: '¥120',
                    detail: '本期',
                  ),
                  const SizedBox(height: 12),
                  AnalyticsConclusionCard(
                    title: '自动结论',
                    message: '消费节奏稳定',
                    color: Colors.green,
                    onTap: () => setState(() => openedConclusion = true),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('卡片表面'), findsOneWidget);
    expect(find.text('¥1,200'), findsOneWidget);
    await tester.tap(find.text('趋势'));
    await tester.pump();
    expect(selected, '趋势');

    await tester.tap(find.text('自动结论'));
    await tester.pump();
    expect(openedConclusion, isTrue);
  });
}
