import 'package:flutter/widgets.dart';

import 'ledger_store.dart';

class LedgerScope extends InheritedNotifier<LedgerStore> {
  const LedgerScope({
    super.key,
    required LedgerStore store,
    required super.child,
  }) : super(notifier: store);

  static LedgerStore of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<LedgerScope>();
    assert(scope != null, 'LedgerScope not found');
    return scope!.notifier!;
  }

  static LedgerStore read(BuildContext context) {
    final element = context.getElementForInheritedWidgetOfExactType<LedgerScope>();
    assert(element != null, 'LedgerScope not found');
    return (element!.widget as LedgerScope).notifier!;
  }
}
