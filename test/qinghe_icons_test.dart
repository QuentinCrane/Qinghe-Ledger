import 'package:flutter_test/flutter_test.dart';
import 'package:qinghe_ledger/core/qinghe_icons.dart';

void main() {
  test('embedded Phosphor families are used', () {
    expect(QingheIcons.home.fontFamily, QingheIcons.regularFamily);
    expect(QingheIcons.add.fontFamily, QingheIcons.boldFamily);
    expect(QingheIcons.homeSelected.fontFamily, QingheIcons.fillFamily);
  });

  test('category icon keys are unique and resolvable', () {
    final keys = QingheIconCatalog.categoryChoices.map((item) => item.key).toList();
    expect(keys.toSet().length, keys.length);
    for (final choice in QingheIconCatalog.categoryChoices) {
      expect(QingheIconCatalog.fromStoredName(choice.key), choice.icon);
    }
  });

  test('unknown legacy icon names use the category fallback', () {
    expect(QingheIconCatalog.fromStoredName('unknown-icon'), QingheIcons.category);
  });
}
