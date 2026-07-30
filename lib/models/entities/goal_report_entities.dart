part of '../entities.dart';

class Goal {
  const Goal({
    required this.id,
    required this.name,
    required this.targetAmount,
    required this.currentAmount,
    required this.deadline,
    required this.icon,
    required this.color,
    this.userId = 'local',
    this.createdAt,
    this.linkedWalletId,
    this.autoTrackWallet = false,
  });

  final String id;
  final String name;
  final int targetAmount;
  final int currentAmount;
  final DateTime? deadline;
  final String icon;
  final int color;
  final String userId;
  final DateTime? createdAt;
  final String? linkedWalletId;
  final bool autoTrackWallet;

  Goal copyWith({
    String? name,
    int? targetAmount,
    int? currentAmount,
    DateTime? deadline,
    bool clearDeadline = false,
    String? icon,
    int? color,
    String? userId,
    DateTime? createdAt,
    String? linkedWalletId,
    bool? autoTrackWallet,
    bool clearLinkedWallet = false,
  }) {
    return Goal(
      id: id,
      name: name ?? this.name,
      targetAmount: targetAmount ?? this.targetAmount,
      currentAmount: currentAmount ?? this.currentAmount,
      deadline: clearDeadline ? null : (deadline ?? this.deadline),
      icon: icon ?? this.icon,
      color: color ?? this.color,
      userId: userId ?? this.userId,
      createdAt: createdAt ?? this.createdAt,
      linkedWalletId:
          clearLinkedWallet ? null : (linkedWalletId ?? this.linkedWalletId),
      autoTrackWallet: autoTrackWallet ?? this.autoTrackWallet,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'name': name,
        'target_amount': targetAmount,
        'current_amount': currentAmount,
        'deadline': deadline?.toIso8601String(),
        'icon': icon,
        'color': color,
        'created_at': createdAt?.toIso8601String(),
        'linked_wallet_id': linkedWalletId,
        'auto_track_wallet': autoTrackWallet,
      };

  factory Goal.fromJson(Map<String, dynamic> json) {
    return Goal(
      id: _requiredId(json['id']),
      name: _stringOr(json['name'], '储蓄目标'),
      targetAmount: moneyFromStoredValue(json['target_amount']),
      currentAmount: moneyFromStoredValue(json['current_amount']),
      deadline: parseStoredDate(json['deadline']),
      icon: _stringOr(json['icon'], 'savings'),
      color: colorFromStoredValue(json['color'], 0xFF67B99A),
      userId: _stringOr(json['user_id'], 'local'),
      createdAt: parseStoredDate(json['created_at']),
      linkedWalletId: nullableStoredString(json['linked_wallet_id']),
      autoTrackWallet: json['auto_track_wallet'] == true,
    );
  }
}

class ReportSnapshot {
  ReportSnapshot({
    required this.id,
    required this.title,
    required this.start,
    required this.end,
    required this.generatedAt,
    required this.totalExpense,
    required this.totalIncome,
    required this.transactionCount,
    required this.healthScore,
    int? reimbursedAmount,
    int? netExpense,
    int? cashFlow,
    double? savingsRate,
    bool? savingsRateDefined,
    this.sourceRevision,
    this.categoryTotals = const <String, int>{},
    this.extendedStats = const <String, dynamic>{},
    this.period,
    this.reportType,
  })  : reimbursedAmount = reimbursedAmount ?? 0,
        netExpense =
            netExpense ?? max(0, totalExpense - (reimbursedAmount ?? 0)),
        cashFlow =
            cashFlow ?? (totalIncome + (reimbursedAmount ?? 0) - totalExpense),
        savingsRate = savingsRate ??
            (totalIncome <= 0
                ? ((cashFlow ??
                            (totalIncome +
                                (reimbursedAmount ?? 0) -
                                totalExpense)) >
                        0
                    ? 1
                    : 0)
                : ((cashFlow ??
                            (totalIncome +
                                (reimbursedAmount ?? 0) -
                                totalExpense)) /
                        totalIncome)
                    .clamp(-9.99, 1.0)
                    .toDouble()),
        savingsRateDefined = savingsRateDefined ?? totalIncome > 0;

  final bool savingsRateDefined;

  /// Revision of the ledger data used to generate this snapshot.
  /// Legacy reports leave this null and cannot be checked for staleness.
  final int? sourceRevision;

  final String id;
  final String title;
  final DateTime start;
  final DateTime end;
  final DateTime generatedAt;
  final String? period;
  final String? reportType;

  /// All expense entries before reimbursement deduction.
  final int totalExpense;
  final int totalIncome;

  /// Application reimbursement plus imported platform refund deductions.
  final int reimbursedAmount;

  /// Budget/accounting expense after reimbursement and refund deduction.
  final int netExpense;

  /// Actual cash movement: ordinary income + recoveries - gross expense.
  /// It may stay positive when prior-period refunds exceed current spending.
  final int cashFlow;
  final double savingsRate;
  String get savingsRateDisplay => savingsRateDefined
      ? '${(savingsRate * 100).toStringAsFixed(1)}%'
      : '无收入基数';
  final int transactionCount;
  final int healthScore;
  final Map<String, int> categoryTotals;

  /// Preserves all legacy report fields such as topCategory, peakDay,
  /// persona, healthBreakdown, compare, trendData and monthIntensity.
  final Map<String, dynamic> extendedStats;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'period': period ?? '${start.year}-${start.month}',
        'type': reportType ?? 'custom',
        'dateRange': {
          'start': start.toIso8601String(),
          'end': end.toIso8601String(),
        },
        'generatedAt': generatedAt.toIso8601String(),
        'stats': {
          ...extendedStats,
          // Keep totalSpent for compatibility with the old Qinghe export.
          'totalSpent': totalExpense,
          'grossExpense': totalExpense,
          'reimbursedAmount': reimbursedAmount,
          'netExpense': netExpense,
          'totalIncome': totalIncome,
          'cashFlow': cashFlow,
          'savingsRate': savingsRate,
          'savingsRateDefined': savingsRateDefined,
          'sourceRevision': sourceRevision,
          'transactionCount': transactionCount,
          'healthScore': healthScore,
          'categoryTotals': categoryTotals,
        },
      };

  factory ReportSnapshot.fromJson(Map<String, dynamic> json) {
    final stats = _mapOrEmpty(json['stats']);
    final range = _mapOrEmpty(json['dateRange']);
    final now = DateTime.now();
    final period = nullableStoredString(json['period']);
    DateTime inferredStart() {
      final explicit = parseStoredDate(range['start']);
      if (explicit != null) return explicit;
      if (period != null) {
        final monthMatch = RegExp(r'^(\d{4})-(\d{1,2})$').firstMatch(period);
        if (monthMatch != null) {
          return DateTime(
            int.parse(monthMatch.group(1)!),
            int.parse(monthMatch.group(2)!),
          );
        }
        final year = int.tryParse(period);
        if (year != null && period.length == 4) return DateTime(year);
      }
      return now;
    }

    DateTime inferredEnd(DateTime start) {
      final explicit = parseStoredDate(range['end']);
      if (explicit != null) return explicit;
      if (period != null && RegExp(r'^\d{4}$').hasMatch(period)) {
        return DateTime(start.year + 1)
            .subtract(const Duration(microseconds: 1));
      }
      if (period != null && RegExp(r'^\d{4}-\d{1,2}$').hasMatch(period)) {
        return DateTime(start.year, start.month + 1)
            .subtract(const Duration(microseconds: 1));
      }
      return start;
    }

    final inferredReportStart = inferredStart();
    final gross = moneyFromStoredValue(
      stats['grossExpense'] ?? stats['totalSpent'],
    );
    final income = moneyFromStoredValue(stats['totalIncome']);
    final reimbursed = moneyFromStoredValue(stats['reimbursedAmount']);
    final net = stats.containsKey('netExpense')
        ? moneyFromStoredValue(stats['netExpense'])
        : (gross - reimbursed).clamp(0, 1 << 62).toInt();
    final categoryTotals = _mapOrEmpty(stats['categoryTotals']).map(
      (key, value) => MapEntry(key, moneyFromStoredValue(value)),
    );

    return ReportSnapshot(
      id: _requiredId(json['id']),
      title: _stringOr(json['title'], '财务报告'),
      start: inferredReportStart,
      end: inferredEnd(inferredReportStart),
      generatedAt:
          parseStoredDate(json['generatedAt'] ?? json['generated_at']) ?? now,
      period: period,
      reportType: nullableStoredString(json['type']),
      totalExpense: gross,
      totalIncome: income,
      reimbursedAmount: reimbursed,
      netExpense: net,
      cashFlow: stats.containsKey('cashFlow')
          ? moneyFromStoredValue(stats['cashFlow'])
          : income + reimbursed - gross,
      savingsRate: (stats['savingsRate'] as num?)?.toDouble(),
      savingsRateDefined: stats['savingsRateDefined'] as bool? ?? income > 0,
      sourceRevision: (stats['sourceRevision'] as num?)?.toInt(),
      transactionCount: (stats['transactionCount'] as num?)?.toInt() ?? 0,
      healthScore:
          ((stats['healthScore'] as num?)?.toInt() ?? 0).clamp(0, 100).toInt(),
      categoryTotals: categoryTotals,
      extendedStats: Map<String, dynamic>.from(stats),
    );
  }
}

int moneyFromStoredValue(dynamic value) {
  if (value is int) return value;
  if (value is num) return (value * 100).round();
  if (value is String) return moneyFromYuan(value);
  return 0;
}

int colorFromStoredValue(dynamic value, int fallback) {
  if (value is num) return value.toInt();
  if (value is String) {
    var raw = value.trim().toUpperCase();
    raw = raw.replaceFirst('#', '').replaceFirst('0X', '');
    if (raw.length == 6) raw = 'FF$raw';
    return int.tryParse(raw, radix: 16) ?? fallback;
  }
  return fallback;
}

DateTime? parseStoredDate(dynamic value) {
  if (value == null) return null;
  final raw = value.toString().trim();
  if (raw.isEmpty || raw == 'null') return null;
  return DateTime.tryParse(raw);
}

String? nullableStoredString(dynamic value) {
  if (value == null) return null;
  final raw = value.toString().trim();
  if (raw.isEmpty || raw == 'null') return null;
  return raw;
}

String _requiredId(dynamic value) => nullableStoredString(value) ?? newId();

String _stringOr(dynamic value, String fallback) =>
    nullableStoredString(value) ?? fallback;

Map<String, dynamic> _mapOrEmpty(dynamic value) {
  if (value is Map) return value.cast<String, dynamic>();
  return <String, dynamic>{};
}
