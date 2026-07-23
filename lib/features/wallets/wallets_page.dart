import 'package:flutter/material.dart';
import '../../core/qinghe_icons.dart';

import '../../models/entities.dart';
import '../../state/ledger_scope.dart';
import '../../widgets/qinghe_widgets.dart';

class WalletsPage extends StatelessWidget {
  const WalletsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    return Scaffold(
      appBar: AppBar(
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
        padding: const EdgeInsets.all(16),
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
                        QingheIcons.account_balance_wallet,
                        color: Color(wallet.color),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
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

  String _typeLabel(WalletType type) => switch (type) {
        WalletType.daily => '日常',
        WalletType.savings => '储蓄',
        WalletType.credit => '信用',
        WalletType.other => '其他',
      };

  Future<void> _edit(BuildContext context, {Wallet? wallet}) async {
    final store = LedgerScope.read(context);
    final nameController = TextEditingController(text: wallet?.name ?? '');
    final balanceController = TextEditingController(
      text: wallet == null ? '0' : (wallet.balance / 100).toStringAsFixed(2),
    );
    var type = wallet?.type ?? WalletType.daily;

    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.viewInsetsOf(sheetContext).bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                wallet == null ? '新建钱包' : '编辑钱包',
                style: Theme.of(sheetContext)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w900),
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
              DropdownButtonFormField<WalletType>(
                initialValue: type,
                decoration: const InputDecoration(labelText: '类型'),
                items: WalletType.values
                    .map(
                      (value) => DropdownMenuItem(
                        value: value,
                        child: Text(_typeLabel(value)),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setSheetState(() => type = value);
                },
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  if (wallet != null)
                    TextButton(
                      onPressed: () => Navigator.pop(sheetContext, 'delete'),
                      child: const Text('删除'),
                    ),
                  const Spacer(),
                  FilledButton(
                    onPressed: () => Navigator.pop(sheetContext, 'save'),
                    child: const Text('保存'),
                  ),
                ],
              ),
            ],
          ),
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
    );
    if (wallet == null) {
      await store.addWallet(next);
    } else {
      await store.updateWallet(next);
    }
  }
}
