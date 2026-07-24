import 'package:flutter/material.dart';

import '../../core/qinghe_icons.dart';
import '../../models/entities.dart';
import '../../state/ledger_scope.dart';
import '../../widgets/qinghe_icon_picker.dart';
import '../../widgets/qinghe_widgets.dart';

class WalletsPage extends StatelessWidget {
  const WalletsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: const Text('钱包管理'),
        actions: [
          IconButton(
            tooltip: '新建钱包',
            onPressed: () => _edit(context),
            icon: const Icon(QingheIcons.add),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
        children: [
          GlassPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('全部钱包余额'),
                const SizedBox(height: 8),
                MoneyText(
                  store.totalBalance,
                  style: Theme.of(context)
                      .textTheme
                      .displaySmall
                      ?.copyWith(fontWeight: FontWeight.w900),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ...store.wallets.map(
            (wallet) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassPanel(
                onTap: () => _edit(context, wallet: wallet),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor:
                          Color(wallet.color).withValues(alpha: .15),
                      child: Icon(
                        iconFromName(wallet.icon),
                        color: Color(wallet.color),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Builder(
                            builder: (context) {
                              final reconciliation =
                                  store.reconcileWallet(wallet.id);
                              return Text(
                                '${wallet.currency} · ${reconciliation.isBalanced ? '账面已对账' : '待对账 ${moneyText(reconciliation.difference.abs())}'}',
                                style: Theme.of(context).textTheme.labelSmall,
                              );
                            },
                          ),
                          Text(
                            wallet.name,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          Text(
                            _typeLabel(wallet.type),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    MoneyText(wallet.balance),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _typeLabel(WalletType type) => switch (type) {
        WalletType.daily => '日常',
        WalletType.savings => '储蓄',
        WalletType.credit => '信用',
        WalletType.other => '其他',
      };

  static String _defaultIcon(WalletType type) => switch (type) {
        WalletType.daily => 'wallet',
        WalletType.savings => 'piggy_bank',
        WalletType.credit => 'credit_card',
        WalletType.other => 'coins',
      };

  static Future<void> _edit(BuildContext context, {Wallet? wallet}) async {
    final store = LedgerScope.read(context);
    final nameController = TextEditingController(text: wallet?.name ?? '');
    final balanceController = TextEditingController(
      text: wallet == null ? '0' : (wallet.balance / 100).toStringAsFixed(2),
    );
    var type = wallet?.type ?? WalletType.daily;
    var iconKey = wallet?.icon ?? _defaultIcon(type);

    final result = await showQingheFormSheet<String>(
      context: context,
      title: wallet == null ? '新建钱包' : '编辑钱包',
      heightFactor: .9,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => ListView(
          padding: EdgeInsets.fromLTRB(
            20,
            18,
            20,
            MediaQuery.viewInsetsOf(sheetContext).bottom + 24,
          ),
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor:
                      Theme.of(sheetContext).colorScheme.primaryContainer,
                  child: Icon(iconFromName(iconKey), size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '钱包图标和类型都可以稍后修改',
                    style: Theme.of(sheetContext).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: '名称'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: balanceController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: '当前余额',
                prefixText: '¥ ',
              ),
            ),
            const SizedBox(height: 12),
            QingheSelectField<WalletType>(
              label: '钱包类型',
              value: type,
              leading: QingheIcons.wallet,
              options: WalletType.values
                  .map(
                    (value) => QingheSelectOption(
                      value: value,
                      label: _typeLabel(value),
                      icon: iconFromName(_defaultIcon(value)),
                    ),
                  )
                  .toList(growable: false),
              onChanged: (value) {
                setSheetState(() {
                  final wasDefault = iconKey == _defaultIcon(type);
                  type = value;
                  if (wasDefault) iconKey = _defaultIcon(value);
                });
              },
            ),
            const SizedBox(height: 12),
            InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () async {
                final selected = await showQingheIconPickerSheet(
                  context: sheetContext,
                  selectedKey: iconKey,
                  title: '选择钱包图标',
                );
                if (selected != null) setSheetState(() => iconKey = selected);
              },
              child: Ink(
                padding:
                    const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
                decoration: BoxDecoration(
                  color: Theme.of(sheetContext)
                      .colorScheme
                      .surfaceContainerHighest
                      .withValues(alpha: .55),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Theme.of(sheetContext)
                        .colorScheme
                        .outlineVariant
                        .withValues(alpha: .48),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(iconFromName(iconKey)),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('钱包图标', style: TextStyle(fontSize: 11)),
                          SizedBox(height: 2),
                          Text('点击选择',
                              style: TextStyle(fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
                    const Icon(QingheIcons.next, size: 18),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                if (wallet != null)
                  TextButton.icon(
                    onPressed: () => Navigator.pop(sheetContext, 'delete'),
                    icon: const Icon(QingheIcons.delete, size: 18),
                    label: const Text('删除'),
                  ),
                const Spacer(),
                FilledButton.icon(
                  onPressed: () => Navigator.pop(sheetContext, 'save'),
                  icon: const Icon(QingheIcons.check, size: 18),
                  label: const Text('保存'),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    final name = nameController.text.trim();
    final balance = moneyFromYuan(balanceController.text);
    nameController.dispose();
    balanceController.dispose();

    if (result == 'delete' && wallet != null) {
      final deleted = await store.deleteWallet(wallet.id);
      if (!deleted && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('钱包仍有关联流水，或它是最后一个钱包，不能删除')),
        );
      }
      return;
    }
    if (result != 'save') return;
    final next = Wallet(
      id: wallet?.id ?? newId(),
      name: name.isEmpty ? '未命名钱包' : name,
      type: type,
      balance: balance,
      color: wallet?.color ?? 0xFF58B89A,
      icon: iconKey,
      currency: store.currency,
      openingBalance: wallet?.openingBalance,
      createdAt: wallet?.createdAt ?? DateTime.now(),
    );
    if (wallet == null) {
      await store.addWallet(next);
    } else {
      await store.updateWallet(next);
    }
  }
}
