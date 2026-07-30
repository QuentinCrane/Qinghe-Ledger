import 'dart:math';

part 'entities/wallet_entities.dart';
part 'entities/entry_entities.dart';
part 'entities/import_entities.dart';
part 'entities/budget_entities.dart';
part 'entities/goal_report_entities.dart';

enum EntryType { expense, income }

enum WalletType { daily, savings, credit, other }

enum BudgetStatus { active, archived }

enum ReimbursementStatus { none, pending, partial, reimbursed }

enum BudgetCalculationType { manual, formula, calendar }

enum RefundMatchConfidence { none, probable, exact }

String newId() {
  final timestamp = DateTime.now().microsecondsSinceEpoch;
  final random = Random.secure().nextInt(1 << 32);
  return '$timestamp-$random';
}

int moneyFromYuan(String value) {
  final normalized = value.trim().replaceAll(',', '');
  return ((double.tryParse(normalized) ?? 0) * 100).round();
}

bool _moneyMasked = false;
bool _moneyShowCents = true;
String _moneyCurrency = 'CNY';

void setMoneyMask(bool value) {
  _moneyMasked = value;
}

void setMoneyShowCents(bool value) {
  _moneyShowCents = value;
}

void setMoneyCurrency(String value) {
  const allowed = {'CNY', 'USD', 'EUR', 'GBP', 'JPY'};
  _moneyCurrency = allowed.contains(value) ? value : 'CNY';
}

String get _moneySymbol => switch (_moneyCurrency) {
      'USD' => r'$',
      'EUR' => '€',
      'GBP' => '£',
      'JPY' => '¥',
      _ => '¥',
    };

String moneyText(int cents) {
  if (_moneyMasked) return '$_moneySymbol••••';
  final showDecimals = _moneyShowCents && _moneyCurrency != 'JPY';
  final value = cents / 100;
  return '$_moneySymbol${value.toStringAsFixed(showDecimals ? 2 : 0)}';
}
