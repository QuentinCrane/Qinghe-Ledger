part of '../entities.dart';

class Budget {
  const Budget({
    required this.id,
    required this.name,
    required this.totalAmount,
    required this.start,
    required this.end,
    required this.status,
    required this.createdAt,
    this.archivedAt,
    this.userId = 'local',
  });

  final String id;
  final String name;
  final int totalAmount;
  final DateTime start;
  final DateTime end;
  final BudgetStatus status;
  final DateTime createdAt;
  final DateTime? archivedAt;
  final String userId;

  String get period {
    final inclusiveDays = end.difference(start).inDays + 1;
    if (start.day == 1 &&
        end.year == start.year &&
        end.month == start.month + 1 &&
        end.day == 1 &&
        end.hour == 0) {
      return 'monthly';
    }
    if (start.month == 1 && start.day == 1 && inclusiveDays >= 365) {
      return 'yearly';
    }
    final nextMonth = DateTime(start.year, start.month + 1);
    if (start.day == 1 &&
        end.isAfter(nextMonth.subtract(const Duration(days: 1)))) {
      return 'monthly';
    }
    return 'custom';
  }

  Budget copyWith({
    String? name,
    int? totalAmount,
    DateTime? start,
    DateTime? end,
    BudgetStatus? status,
    DateTime? archivedAt,
    bool clearArchivedAt = false,
    String? userId,
  }) {
    return Budget(
      id: id,
      name: name ?? this.name,
      totalAmount: totalAmount ?? this.totalAmount,
      start: start ?? this.start,
      end: end ?? this.end,
      status: status ?? this.status,
      createdAt: createdAt,
      archivedAt: clearArchivedAt ? null : (archivedAt ?? this.archivedAt),
      userId: userId ?? this.userId,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'name': name,
        'total_amount': totalAmount,
        'start_date': start.toIso8601String(),
        'end_date': end.toIso8601String(),
        'status': status.name,
        'archived_at': archivedAt?.toIso8601String(),
        'created_at': createdAt.toIso8601String(),
        'period': period,
      };

  factory Budget.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    final createdAt = parseStoredDate(json['created_at']) ?? now;
    final explicitStart = parseStoredDate(json['start_date']);
    final explicitEnd = parseStoredDate(json['end_date']);
    final period = json['period']?.toString();

    DateTime inferredStart() {
      if (explicitStart != null) return explicitStart;
      if (period == 'yearly' || period == 'year') {
        return DateTime(createdAt.year);
      }
      return DateTime(createdAt.year, createdAt.month);
    }

    DateTime inferredEnd(DateTime start) {
      if (explicitEnd != null) return explicitEnd;
      if (period == 'yearly' || period == 'year') {
        return DateTime(start.year + 1).subtract(const Duration(seconds: 1));
      }
      return DateTime(start.year, start.month + 1)
          .subtract(const Duration(seconds: 1));
    }

    final start = inferredStart();
    return Budget(
      id: _requiredId(json['id']),
      name: _stringOr(json['name'], '预算'),
      totalAmount: moneyFromStoredValue(json['total_amount']),
      start: start,
      end: inferredEnd(start),
      status: json['status'] == 'archived'
          ? BudgetStatus.archived
          : BudgetStatus.active,
      createdAt: createdAt,
      archivedAt: parseStoredDate(json['archived_at']),
      userId: _stringOr(json['user_id'], 'local'),
    );
  }
}

class BudgetAllocation {
  const BudgetAllocation({required this.date, required this.amount});

  final DateTime date;
  final int amount;

  Map<String, dynamic> toJson() => {
        'date': date.toIso8601String(),
        'amount': amount,
      };

  factory BudgetAllocation.fromJson(Map<String, dynamic> json) {
    return BudgetAllocation(
      date: parseStoredDate(json['date']) ?? DateTime.now(),
      amount: moneyFromStoredValue(json['amount']),
    );
  }
}

class BudgetItem {
  const BudgetItem({
    required this.id,
    required this.budgetId,
    required this.name,
    required this.amount,
    required this.categoryId,
    required this.icon,
    required this.color,
    this.calculationType = BudgetCalculationType.manual,
    this.formulaDays = 0,
    this.formulaDailyCost = 0,
    this.allocations = const <BudgetAllocation>[],
    this.createdAt,
  });

  final String id;
  final String budgetId;
  final String name;
  final int amount;
  final String? categoryId;
  final String icon;
  final int color;
  final BudgetCalculationType calculationType;
  final int formulaDays;
  final int formulaDailyCost;
  final List<BudgetAllocation> allocations;
  final DateTime? createdAt;

  int get configuredAmount => switch (calculationType) {
        BudgetCalculationType.formula => formulaDays * formulaDailyCost,
        BudgetCalculationType.calendar => allocations.fold<int>(
            0,
            (sum, allocation) => sum + allocation.amount,
          ),
        BudgetCalculationType.manual => amount,
      };

  BudgetItem copyWith({
    String? name,
    int? amount,
    String? categoryId,
    bool clearCategoryId = false,
    String? icon,
    int? color,
    BudgetCalculationType? calculationType,
    int? formulaDays,
    int? formulaDailyCost,
    List<BudgetAllocation>? allocations,
    DateTime? createdAt,
  }) {
    return BudgetItem(
      id: id,
      budgetId: budgetId,
      name: name ?? this.name,
      amount: amount ?? this.amount,
      categoryId: clearCategoryId ? null : categoryId ?? this.categoryId,
      icon: icon ?? this.icon,
      color: color ?? this.color,
      calculationType: calculationType ?? this.calculationType,
      formulaDays: formulaDays ?? this.formulaDays,
      formulaDailyCost: formulaDailyCost ?? this.formulaDailyCost,
      allocations: allocations ?? this.allocations,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'budget_id': budgetId,
        'name': name,
        'budget_amount': amount,
        // Runtime caches are deliberately exported as derived hints only.
        'spent_amount': 0,
        'pending_reimbursement_amount': 0,
        'category': categoryId,
        'icon': icon,
        'color': color,
        'calculation_type': calculationType.name,
        'formula_params': {
          'days': formulaDays,
          'daily_cost': formulaDailyCost,
        },
        'allocations': allocations.map((item) => item.toJson()).toList(),
        'created_at': createdAt?.toIso8601String(),
      };

  factory BudgetItem.fromJson(Map<String, dynamic> json) {
    final typeName = json['calculation_type']?.toString();
    final calculationType = BudgetCalculationType.values.firstWhere(
      (value) => value.name == typeName,
      orElse: () => BudgetCalculationType.manual,
    );
    final formula = _mapOrEmpty(json['formula_params']);
    final days = (formula['days'] as num?)?.toInt() ?? 0;
    final dailyCost = moneyFromStoredValue(formula['daily_cost']);
    final allocations = (json['allocations'] as List?)
            ?.whereType<Map>()
            .map(
              (item) => BudgetAllocation.fromJson(
                item.cast<String, dynamic>(),
              ),
            )
            .toList(growable: false) ??
        const <BudgetAllocation>[];
    final storedAmount = moneyFromStoredValue(json['budget_amount']);
    final derivedAmount = switch (calculationType) {
      BudgetCalculationType.formula => days * dailyCost,
      BudgetCalculationType.calendar => allocations.fold<int>(
          0,
          (sum, allocation) => sum + allocation.amount,
        ),
      BudgetCalculationType.manual => storedAmount,
    };
    return BudgetItem(
      id: _requiredId(json['id']),
      budgetId: _stringOr(json['budget_id'], ''),
      name: _stringOr(json['name'], '预算项'),
      amount: storedAmount > 0 ? storedAmount : derivedAmount,
      categoryId: nullableStoredString(json['category']),
      icon: _stringOr(json['icon'], 'category'),
      color: colorFromStoredValue(json['color'], 0xFF67B99A),
      calculationType: calculationType,
      formulaDays: days,
      formulaDailyCost: dailyCost,
      allocations: allocations,
      createdAt: parseStoredDate(json['created_at']),
    );
  }
}

class BudgetTemplateItem {
  const BudgetTemplateItem({
    required this.name,
    required this.amount,
    required this.categoryId,
    required this.icon,
    required this.color,
    this.calculationType = BudgetCalculationType.manual,
    this.formulaDays = 0,
    this.formulaDailyCost = 0,
    this.allocations = const <BudgetAllocation>[],
  });

  final String name;
  final int amount;
  final String? categoryId;
  final String icon;
  final int color;
  final BudgetCalculationType calculationType;
  final int formulaDays;
  final int formulaDailyCost;
  final List<BudgetAllocation> allocations;

  BudgetTemplateItem copyWith({
    String? name,
    int? amount,
    String? categoryId,
    bool clearCategoryId = false,
    String? icon,
    int? color,
    BudgetCalculationType? calculationType,
    int? formulaDays,
    int? formulaDailyCost,
    List<BudgetAllocation>? allocations,
  }) {
    return BudgetTemplateItem(
      name: name ?? this.name,
      amount: amount ?? this.amount,
      categoryId: clearCategoryId ? null : (categoryId ?? this.categoryId),
      icon: icon ?? this.icon,
      color: color ?? this.color,
      calculationType: calculationType ?? this.calculationType,
      formulaDays: formulaDays ?? this.formulaDays,
      formulaDailyCost: formulaDailyCost ?? this.formulaDailyCost,
      allocations: allocations ?? this.allocations,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'budget_amount': amount,
        'category': categoryId,
        'icon': icon,
        'color': color,
        'calculation_type': calculationType.name,
        'formula_params': {
          'days': formulaDays,
          'daily_cost': formulaDailyCost,
        },
        'allocations': allocations.map((item) => item.toJson()).toList(),
      };

  factory BudgetTemplateItem.fromJson(Map<String, dynamic> json) {
    final typeName = json['calculation_type']?.toString();
    final calculationType = BudgetCalculationType.values.firstWhere(
      (value) => value.name == typeName,
      orElse: () => BudgetCalculationType.manual,
    );
    final formula = _mapOrEmpty(json['formula_params']);
    final days = (formula['days'] as num?)?.toInt() ?? 0;
    final dailyCost = moneyFromStoredValue(formula['daily_cost']);
    final allocations = (json['allocations'] as List?)
            ?.whereType<Map>()
            .map(
              (item) => BudgetAllocation.fromJson(
                item.cast<String, dynamic>(),
              ),
            )
            .toList(growable: false) ??
        const <BudgetAllocation>[];
    final storedAmount = moneyFromStoredValue(
      json['budget_amount'] ?? json['amount'],
    );
    final derivedAmount = switch (calculationType) {
      BudgetCalculationType.formula => days * dailyCost,
      BudgetCalculationType.calendar => allocations.fold<int>(
          0,
          (sum, allocation) => sum + allocation.amount,
        ),
      BudgetCalculationType.manual => storedAmount,
    };
    return BudgetTemplateItem(
      name: _stringOr(json['name'], '预算项'),
      amount: storedAmount > 0 ? storedAmount : derivedAmount,
      categoryId: nullableStoredString(
        json['category'] ?? json['category_id'],
      ),
      icon: _stringOr(json['icon'], 'category'),
      color: colorFromStoredValue(json['color'], 0xFF67B99A),
      calculationType: calculationType,
      formulaDays: days,
      formulaDailyCost: dailyCost,
      allocations: allocations,
    );
  }
}

class BudgetTemplate {
  const BudgetTemplate({
    required this.id,
    required this.name,
    required this.totalAmount,
    required this.items,
    required this.createdAt,
  });

  final String id;
  final String name;
  final int totalAmount;
  final List<BudgetTemplateItem> items;
  final DateTime createdAt;

  BudgetTemplate copyWith({
    String? name,
    int? totalAmount,
    List<BudgetTemplateItem>? items,
  }) {
    return BudgetTemplate(
      id: id,
      name: name ?? this.name,
      totalAmount: totalAmount ?? this.totalAmount,
      items: items ?? this.items,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'totalAmount': totalAmount,
        'items': items.map((item) => item.toJson()).toList(),
        'created_at': createdAt.toIso8601String(),
      };

  factory BudgetTemplate.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final items = rawItems is List
        ? rawItems
            .whereType<Map>()
            .map(
              (item) => BudgetTemplateItem.fromJson(
                item.cast<String, dynamic>(),
              ),
            )
            .toList(growable: false)
        : const <BudgetTemplateItem>[];
    final itemTotal = items.fold<int>(0, (sum, item) => sum + item.amount);
    return BudgetTemplate(
      id: _requiredId(json['id']),
      name: _stringOr(json['name'], '预算模板'),
      totalAmount: moneyFromStoredValue(
        json['totalAmount'] ?? json['total_amount'],
      ).clamp(itemTotal, 1 << 62).toInt(),
      items: items,
      createdAt: parseStoredDate(json['created_at']) ?? DateTime.now(),
    );
  }
}

class BudgetSettlement {
  const BudgetSettlement({
    required this.id,
    required this.budgetId,
    required this.budgetName,
    required this.start,
    required this.end,
    required this.settledAt,
    required this.totalAmount,
    required this.grossExpense,
    required this.reimbursedAmount,
    required this.netSpent,
    required this.transactionCount,
    required this.categoryTotals,
    required this.note,
  });

  final String id;
  final String budgetId;
  final String budgetName;
  final DateTime start;
  final DateTime end;
  final DateTime settledAt;
  final int totalAmount;
  final int grossExpense;
  final int reimbursedAmount;
  final int netSpent;
  final int transactionCount;
  final Map<String, int> categoryTotals;
  final String note;

  int get remaining => totalAmount - netSpent;

  double get utilization => totalAmount <= 0 ? 0 : netSpent / totalAmount;

  Map<String, dynamic> toJson() => {
        'id': id,
        'budget_id': budgetId,
        'budget_name': budgetName,
        'start_date': start.toIso8601String(),
        'end_date': end.toIso8601String(),
        'settled_at': settledAt.toIso8601String(),
        'total_amount': totalAmount,
        'gross_expense': grossExpense,
        'reimbursed_amount': reimbursedAmount,
        'net_spent': netSpent,
        'transaction_count': transactionCount,
        'category_totals': categoryTotals,
        'note': note,
      };

  factory BudgetSettlement.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    final rawCategories = _mapOrEmpty(json['category_totals']);
    return BudgetSettlement(
      id: _requiredId(json['id']),
      budgetId: _stringOr(json['budget_id'], ''),
      budgetName: _stringOr(json['budget_name'], '预算结算'),
      start: parseStoredDate(json['start_date']) ?? now,
      end: parseStoredDate(json['end_date']) ?? now,
      settledAt: parseStoredDate(json['settled_at']) ?? now,
      totalAmount: moneyFromStoredValue(json['total_amount']),
      grossExpense: moneyFromStoredValue(json['gross_expense']),
      reimbursedAmount: moneyFromStoredValue(json['reimbursed_amount']),
      netSpent: moneyFromStoredValue(json['net_spent']),
      transactionCount: (json['transaction_count'] as num?)?.toInt() ?? 0,
      categoryTotals: rawCategories.map(
        (key, value) => MapEntry(key, moneyFromStoredValue(value)),
      ),
      note: _stringOr(json['note'], ''),
    );
  }
}
