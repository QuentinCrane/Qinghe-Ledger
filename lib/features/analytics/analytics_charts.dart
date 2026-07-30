import 'dart:math';
import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../core/qinghe_icons.dart';
import '../../core/qinghe_motion.dart';

import '../../models/entities.dart';
import 'domain/analytics_engine.dart';

part 'charts/trend_charts.dart';
part 'charts/breakdown_charts.dart';
part 'charts/cash_flow_charts.dart';
part 'charts/ranked_charts.dart';

abstract final class AnalyticsPalette {
  static const expense = Color(0xFFF2643B);
  static const income = Color(0xFF3B82C4);
  static const reimbursement = Color(0xFF8C6DD7);
  static const positive = Color(0xFF2F9A78);
  static const warning = Color(0xFFE4A13A);

  static const categories = <Color>[
    Color(0xFF2F9A78),
    Color(0xFF4F8FD8),
    Color(0xFFF09A5B),
    Color(0xFF8B74D6),
    Color(0xFFE06F82),
    Color(0xFF59A9A4),
    Color(0xFFD3A53F),
    Color(0xFF708096),
  ];
}

Color analyticsCategoryColor(CategoryAnalytics item, int index) {
  return switch (item.categoryId) {
    'food' => const Color(0xFFF26A3D),
    'housing' => const Color(0xFF2F9A78),
    'transport' => const Color(0xFF62AAA3),
    'shopping' => const Color(0xFF4F8FD8),
    'entertainment' => const Color(0xFF8B74D6),
    'education' => const Color(0xFFE06F82),
    'medical' => const Color(0xFFD95F59),
    'clothing' => const Color(0xFFD3A53F),
    'fund_transfer' => const Color(0xFF708096),
    'other' => const Color(0xFFB49C70),
    _ =>
      AnalyticsPalette.categories[index % AnalyticsPalette.categories.length],
  };
}

Path _smoothPath(List<Offset> points) {
  final path = Path();
  if (points.isEmpty) return path;
  path.moveTo(points.first.dx, points.first.dy);
  if (points.length == 1) return path;
  for (var index = 1; index < points.length; index++) {
    final previous = points[index - 1];
    final current = points[index];
    final controlX = (previous.dx + current.dx) / 2;
    path.cubicTo(
      controlX,
      previous.dy,
      controlX,
      current.dy,
      current.dx,
      current.dy,
    );
  }
  return path;
}

int _niceMaximum(int value) {
  if (value <= 0) return 1;
  final magnitude = pow(10, max(0, value.toString().length - 1)).toInt();
  final normalized = value / magnitude;
  final nice = normalized <= 1
      ? 1
      : normalized <= 2
          ? 2
          : normalized <= 5
              ? 5
              : 10;
  return nice * magnitude;
}

String _compactMoney(int cents) {
  final yuan = cents / 100;
  if (yuan.abs() >= 10000) return '${(yuan / 10000).toStringAsFixed(1)}万';
  if (yuan.abs() >= 1000) return '${(yuan / 1000).toStringAsFixed(1)}k';
  return yuan.toStringAsFixed(yuan.abs() >= 100 ? 0 : 1);
}

void _paintText(
  Canvas canvas,
  String text,
  Offset offset,
  TextStyle style,
) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
  )..layout();
  painter.paint(canvas, offset);
}
