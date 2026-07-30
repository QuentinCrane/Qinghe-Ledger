import 'package:flutter/material.dart';
import '../../core/qinghe_icons.dart';

import '../../models/entities.dart';
import '../../state/ledger_scope.dart';
import '../../widgets/qinghe_widgets.dart';
import '../analytics/analytics_period_picker.dart';

class EntryEditorPage extends StatefulWidget {
  const EntryEditorPage({super.key, this.existing});

  final LedgerEntry? existing;

  @override
  State<EntryEditorPage> createState() => _EntryEditorPageState();
}

class _EntryEditorPageState extends State<EntryEditorPage> {
  late EntryType type;
  late TextEditingController amountController;
  late TextEditingController descriptionController;
  late TextEditingController reimbursementController;
  late TextEditingController tagsController;
  late DateTime date;
  bool defaultsApplied = false;

  String? walletId;
  String? categoryId;
  String? budgetId;
  String? budgetItemId;
  bool reimbursable = false;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    final entry = widget.existing;
    type = entry?.type ?? EntryType.expense;
    amountController = TextEditingController(
      text: entry == null ? '' : (entry.amount / 100).toStringAsFixed(2),
    );
    descriptionController = TextEditingController(
      text: entry?.description ?? '',
    );
    reimbursementController = TextEditingController(
      text: entry == null
          ? ''
          : (entry.reimbursementExpected / 100).toStringAsFixed(2),
    );
    tagsController = TextEditingController(
      text: entry?.tags.join('，') ?? '',
    );
    date = entry?.date ?? DateTime.now();
    walletId = entry?.walletId;
    categoryId = entry?.categoryId;
    budgetId = entry?.budgetId;
    budgetItemId = entry?.budgetItemId;
    reimbursable = (entry?.reimbursementExpected ?? 0) > 0;
  }

  @override
  void dispose() {
    amountController.dispose();
    descriptionController.dispose();
    reimbursementController.dispose();
    tagsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    if (!defaultsApplied && widget.existing == null) {
      type = store.defaultEntryType == 'income'
          ? EntryType.income
          : EntryType.expense;
      walletId = store.wallets.any(
        (wallet) => wallet.id == store.defaultWalletId,
      )
          ? store.defaultWalletId
          : null;
      categoryId = type == EntryType.expense
          ? store.defaultExpenseCategoryId
          : store.defaultIncomeCategoryId;
      defaultsApplied = true;
    }
    final categories =
        store.categories.where((item) => item.type == type).toList();
    final activeBudgets = store.budgets
        .where((budget) => budget.status == BudgetStatus.active)
        .toList();

    walletId ??= store.wallets.first.id;
    if (categories.isNotEmpty &&
        !categories.any((category) => category.id == categoryId)) {
      categoryId = categories.first.id;
    }
    final budgetItems =
        store.budgetItems.where((item) => item.budgetId == budgetId).toList();
    if (budgetItemId != null &&
        !budgetItems.any((item) => item.id == budgetItemId)) {
      budgetItemId = null;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? '记一笔' : '编辑流水'),
        actions: [
          if (widget.existing != null)
            IconButton(
              tooltip: '删除',
              onPressed: () => _delete(context),
              icon: const Icon(QingheIcons.delete_outline),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          SegmentedButton<EntryType>(
            segments: const [
              ButtonSegment(
                value: EntryType.expense,
                label: Text('支出'),
                icon: Icon(QingheIcons.north_east),
              ),
              ButtonSegment(
                value: EntryType.income,
                label: Text('收入'),
                icon: Icon(QingheIcons.south_west),
              ),
            ],
            selected: {type},
            onSelectionChanged: (selection) {
              setState(() {
                type = selection.first;
                final matching = store.categories
                    .where((category) => category.type == type)
                    .toList();
                categoryId = matching.isEmpty ? null : matching.first.id;
                if (type == EntryType.income) {
                  budgetId = null;
                  budgetItemId = null;
                  reimbursable = false;
                }
              });
            },
          ),
          if (widget.existing != null &&
              widget.existing!.source != 'manual') ...[
            const SizedBox(height: 14),
            GlassPanel(
              radius: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(QingheIcons.receipt_long_outlined, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        '外部账单信息 · ${_sourceLabel(widget.existing!.source)}',
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if ((widget.existing!.counterparty ?? '').trim().isNotEmpty)
                    Text('交易对方：${widget.existing!.counterparty}'),
                  if ((widget.existing!.originalCategory ?? '')
                      .trim()
                      .isNotEmpty)
                    Text('平台分类：${widget.existing!.originalCategory}'),
                  if ((widget.existing!.paymentMethod ?? '').trim().isNotEmpty)
                    Text('支付方式：${widget.existing!.paymentMethod}'),
                  if ((widget.existing!.transactionStatus ?? '')
                      .trim()
                      .isNotEmpty)
                    Text('交易状态：${widget.existing!.transactionStatus}'),
                  if ((widget.existing!.externalId ?? '').trim().isNotEmpty)
                    Text(
                      '交易单号：${widget.existing!.externalId}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  const SizedBox(height: 6),
                  Text(
                    widget.existing!.affectsBalance
                        ? '这笔导入记录会参与钱包余额联动。'
                        : '这笔历史导入记录不会改变当前钱包余额。',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          TextField(
            controller: amountController,
            autofocus: widget.existing == null,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: Theme.of(context)
                .textTheme
                .displaySmall
                ?.copyWith(fontWeight: FontWeight.w900),
            decoration:
                const InputDecoration(prefixText: '¥ ', labelText: '金额'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: descriptionController,
            decoration: const InputDecoration(
              labelText: '备注',
              prefixIcon: Icon(QingheIcons.edit_note_rounded),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: tagsController,
            decoration: const InputDecoration(
              labelText: '标签（可选）',
              hintText: '例如：旅行，项目A，可报销',
              prefixIcon: Icon(QingheIcons.sell_outlined),
              helperText: '使用逗号分隔，可在高级分析中交叉筛选',
            ),
          ),
          if (store.allTransactionTags.isNotEmpty) ...[
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: store.allTransactionTags.take(10).map((tag) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 7),
                    child: ActionChip(
                      label: Text(tag),
                      onPressed: () {
                        final existingTags = tagsController.text
                            .split(RegExp(r'[,，;；]'))
                            .map((value) => value.trim())
                            .where((value) => value.isNotEmpty)
                            .toSet();
                        if (existingTags.add(tag)) {
                          tagsController.text = existingTags.join('，');
                        }
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            borderRadius: BorderRadius.circular(18),
            initialValue: walletId,
            decoration: const InputDecoration(
              labelText: '钱包',
              prefixIcon: Icon(QingheIcons.account_balance_wallet_outlined),
            ),
            items: store.wallets
                .map(
                  (wallet) => DropdownMenuItem(
                    value: wallet.id,
                    child:
                        Text('${wallet.name} · ${moneyText(wallet.balance)}'),
                  ),
                )
                .toList(),
            onChanged: (value) => setState(() => walletId = value),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            borderRadius: BorderRadius.circular(18),
            initialValue: categoryId,
            decoration: const InputDecoration(
              labelText: '分类',
              prefixIcon: Icon(QingheIcons.category_outlined),
            ),
            items: categories
                .map(
                  (category) => DropdownMenuItem(
                    value: category.id,
                    child: Row(
                      children: [
                        Icon(iconFromName(category.icon), size: 18),
                        const SizedBox(width: 10),
                        Text(category.name),
                      ],
                    ),
                  ),
                )
                .toList(),
            onChanged: (value) => setState(() => categoryId = value),
          ),
          const SizedBox(height: 14),
          ListTile(
            tileColor: Theme.of(context)
                .colorScheme
                .surfaceContainerHighest
                .withValues(alpha: .45),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            leading: const Icon(QingheIcons.calendar_today_outlined),
            title: const Text('发生日期'),
            subtitle: Text(_formatDate(date)),
            onTap: () async {
              final value = await showQingheDatePicker(
                context: context,
                firstDate: DateTime(2000),
                lastDate: DateTime(2100),
                initialDate: date,
                title: '选择发生日期',
              );
              if (value != null && mounted) setState(() => date = value);
            },
          ),
          if (type == EntryType.expense) ...[
            const SizedBox(height: 14),
            DropdownButtonFormField<String?>(
              borderRadius: BorderRadius.circular(18),
              initialValue: budgetId,
              decoration: const InputDecoration(
                labelText: '关联预算（可选）',
                prefixIcon: Icon(QingheIcons.pie_chart_outline),
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('不计入预算'),
                ),
                ...activeBudgets.map(
                  (budget) => DropdownMenuItem<String?>(
                    value: budget.id,
                    child: Text(budget.name),
                  ),
                ),
              ],
              onChanged: (value) {
                setState(() {
                  budgetId = value;
                  budgetItemId = null;
                });
              },
            ),
            if (budgetId != null && budgetItems.isNotEmpty) ...[
              const SizedBox(height: 14),
              DropdownButtonFormField<String?>(
                borderRadius: BorderRadius.circular(18),
                initialValue: budgetItemId,
                decoration: const InputDecoration(labelText: '预算小项（可选）'),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('仅计入总预算'),
                  ),
                  ...budgetItems.map(
                    (item) => DropdownMenuItem<String?>(
                      value: item.id,
                      child: Text(item.name),
                    ),
                  ),
                ],
                onChanged: (value) => setState(() => budgetItemId = value),
              ),
            ],
            const SizedBox(height: 8),
            SwitchListTile(
              value: reimbursable,
              title: const Text('这笔支出需要报销'),
              subtitle: const Text('报销到账后会降低预算净消耗'),
              onChanged: (value) => setState(() => reimbursable = value),
            ),
            if (reimbursable)
              TextField(
                controller: reimbursementController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: '预计报销金额',
                  prefixText: '¥ ',
                ),
              ),
          ],
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: saving ? null : () => _save(context),
            icon: saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(QingheIcons.check_rounded),
            label: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(widget.existing == null ? '保存记录' : '保存修改'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _save(BuildContext context) async {
    final store = LedgerScope.read(context);
    final amount = moneyFromYuan(amountController.text);
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入有效金额')),
      );
      return;
    }
    if (walletId == null || categoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请选择钱包和分类')),
      );
      return;
    }

    final reimbursementExpected = reimbursable
        ? moneyFromYuan(reimbursementController.text).clamp(0, amount).toInt()
        : 0;
    final old = widget.existing;
    final reimbursedAmount =
        old?.reimbursedAmount.clamp(0, reimbursementExpected).toInt() ?? 0;
    final reimbursementStatus = reimbursementExpected == 0
        ? ReimbursementStatus.none
        : reimbursedAmount >= reimbursementExpected
            ? ReimbursementStatus.reimbursed
            : reimbursedAmount > 0
                ? ReimbursementStatus.partial
                : ReimbursementStatus.pending;

    setState(() => saving = true);
    try {
      final entry = LedgerEntry(
        id: old?.id ?? newId(),
        walletId: walletId!,
        amount: amount,
        description: descriptionController.text.trim(),
        date: date,
        createdAt: old?.createdAt ?? DateTime.now(),
        type: type,
        categoryId: categoryId!,
        budgetId: type == EntryType.expense ? budgetId : null,
        budgetItemId: type == EntryType.expense ? budgetItemId : null,
        reimbursementExpected: reimbursementExpected,
        reimbursedAmount: reimbursedAmount,
        reimbursementStatus: reimbursementStatus,
        reimburseWalletId:
            reimbursementExpected == 0 ? null : old?.reimburseWalletId,
        tags: tagsController.text
            .split(RegExp(r'[,，;；]'))
            .map((value) => value.trim())
            .where((value) => value.isNotEmpty)
            .toSet()
            .take(12)
            .toList(growable: false),
        // Imported-statement metadata must survive normal edits. In particular,
        // affectsBalance=false prevents historical imports from unexpectedly
        // changing the current wallet balance after a user edits the memo or
        // category.
        source: old?.source ?? 'manual',
        externalId: old?.externalId,
        merchantOrderId: old?.merchantOrderId,
        counterparty: old?.counterparty,
        originalCategory: old?.originalCategory,
        paymentMethod: old?.paymentMethod,
        transactionStatus: old?.transactionStatus,
        rawNote: old?.rawNote,
        importBatchId: old?.importBatchId,
        affectsBalance: old?.affectsBalance ?? true,
        excludeFromAnalytics: old?.excludeFromAnalytics ?? false,
        isRefund: old?.isRefund ?? false,
        refundForEntryId: old?.refundForEntryId,
        refundMatchConfidence:
            old?.refundMatchConfidence ?? RefundMatchConfidence.none,
        refundedAmount: old?.refundedAmount ?? 0,
      );
      if (old == null) {
        await store.addEntry(entry);
      } else {
        await store.updateEntry(entry);
      }
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> _delete(BuildContext context) async {
    final store = LedgerScope.read(context);
    if (!store.confirmBeforeDelete) {
      await store.deleteEntry(widget.existing!.id);
      if (mounted) Navigator.pop(context);
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('删除这笔流水？'),
        content: const Text('钱包余额、预算消耗和报销到账会一并回滚。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await store.deleteEntry(widget.existing!.id);
    if (mounted) Navigator.pop(context);
  }

  String _sourceLabel(String source) => switch (source) {
        'wechat' => '微信支付',
        'alipay' => '支付宝',
        _ => source,
      };

  String _formatDate(DateTime value) {
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year}-$month-$day';
  }
}
