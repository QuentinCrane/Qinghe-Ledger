part of '../entities.dart';

class Wallet {
  const Wallet({
    required this.id,
    required this.name,
    required this.type,
    required this.balance,
    required this.color,
    this.userId = 'local',
    this.icon = 'wallet',
    this.currency = 'CNY',
    this.openingBalance,
    this.createdAt,
  });

  final String id;
  final String name;
  final WalletType type;
  final int balance;
  final int color;
  final String userId;
  final String icon;
  final String currency;
  final int? openingBalance;
  final DateTime? createdAt;

  Wallet copyWith({
    String? name,
    WalletType? type,
    int? balance,
    int? color,
    String? userId,
    String? icon,
    String? currency,
    int? openingBalance,
    DateTime? createdAt,
  }) {
    return Wallet(
      id: id,
      name: name ?? this.name,
      type: type ?? this.type,
      balance: balance ?? this.balance,
      color: color ?? this.color,
      userId: userId ?? this.userId,
      icon: icon ?? this.icon,
      currency: currency ?? this.currency,
      openingBalance: openingBalance ?? this.openingBalance,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'name': name,
        'type': type.name,
        'balance': balance,
        'color': color,
        'icon': icon,
        'currency': currency,
        'opening_balance': openingBalance,
        'created_at': createdAt?.toIso8601String(),
      };

  factory Wallet.fromJson(Map<String, dynamic> json) {
    return Wallet(
      id: _requiredId(json['id']),
      name: _stringOr(json['name'], '钱包'),
      type: WalletType.values.firstWhere(
        (value) => value.name == json['type'],
        orElse: () => WalletType.other,
      ),
      balance: moneyFromStoredValue(json['balance']),
      color: colorFromStoredValue(json['color'], 0xFF67B99A),
      userId: _stringOr(json['user_id'], 'local'),
      icon:
          _stringOr(json['icon'], _walletTypeIconKey(json['type']?.toString())),
      currency: _stringOr(json['currency'], 'CNY'),
      openingBalance: json.containsKey('opening_balance')
          ? moneyFromStoredValue(json['opening_balance'])
          : null,
      createdAt: parseStoredDate(json['created_at']),
    );
  }
}

class WalletReconciliation {
  const WalletReconciliation({
    required this.walletId,
    required this.openingBalance,
    required this.periodIncome,
    required this.periodExpense,
    required this.reimbursements,
    required this.expectedBalance,
    required this.currentBalance,
  });

  final String walletId;
  final int openingBalance;
  final int periodIncome;
  final int periodExpense;
  final int reimbursements;
  final int expectedBalance;
  final int currentBalance;

  int get difference => currentBalance - expectedBalance;
  bool get isBalanced => difference == 0;
}

String _walletTypeIconKey(String? type) => switch (type) {
      'savings' => 'piggy_bank',
      'credit' => 'credit_card',
      'other' => 'coins',
      _ => 'wallet',
    };

class Category {
  const Category({
    required this.id,
    required this.name,
    required this.icon,
    required this.type,
    this.isCustom = false,
  });

  final String id;
  final String name;
  final String icon;
  final EntryType type;
  final bool isCustom;

  Category copyWith({
    String? name,
    String? icon,
    EntryType? type,
    bool? isCustom,
  }) {
    return Category(
      id: id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      type: type ?? this.type,
      isCustom: isCustom ?? this.isCustom,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'icon': icon,
        'type': type.name,
        'isCustom': isCustom,
      };

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: _requiredId(json['id']),
      name: _stringOr(json['name'], '分类'),
      icon: _stringOr(json['icon'], 'category'),
      type: json['type'] == 'income' ? EntryType.income : EntryType.expense,
      isCustom: json['isCustom'] == true || json['is_custom'] == true,
    );
  }
}
