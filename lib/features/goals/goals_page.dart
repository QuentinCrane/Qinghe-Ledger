import 'package:flutter/material.dart';
import '../../core/qinghe_icons.dart';

import '../../models/entities.dart';
import '../../state/ledger_scope.dart';
import '../../widgets/qinghe_widgets.dart';

class GoalsPage extends StatelessWidget {
  const GoalsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('存钱目标'),
        actions: [
          IconButton(
            tooltip: '新建目标',
            onPressed: () => _edit(context),
            icon: const Icon(QingheIcons.add),
          ),
        ],
      ),
      body: store.goals.isEmpty
          ? EmptyState(
              icon: QingheIcons.savings_outlined,
              title: '还没有目标',
              message: '为旅行、设备或长期储蓄建立一个进度目标。',
              action: '新建目标',
              onAction: () => _edit(context),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: store.goals.map((goal) {
                final currentAmount = store.goalCurrentAmount(goal);
                final progress = goal.targetAmount == 0
                    ? 0.0
                    : currentAmount / goal.targetAmount;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: GlassPanel(
                    onTap: () => _edit(context, goal: goal),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              backgroundColor:
                                  Color(goal.color).withValues(alpha: .15),
                              child: Icon(
                                QingheIcons.savings,
                                color: Color(goal.color),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                goal.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 17,
                                ),
                              ),
                            ),
                            Text(
                              '${(progress * 100).clamp(0, 999).toStringAsFixed(0)}%',
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        ProgressBar(
                          value: progress,
                          color: Color(goal.color),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '${moneyText(currentAmount)} / '
                          '${moneyText(goal.targetAmount)}',
                        ),
                        if (goal.autoTrackWallet)
                          Text(
                            '跟踪钱包余额 · 不冻结资产',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        if (goal.deadline != null)
                          Text(
                            '目标日期 ${_date(goal.deadline!)}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
    );
  }

  Future<void> _edit(BuildContext context, {Goal? goal}) async {
    final store = LedgerScope.read(context);
    final nameController = TextEditingController(text: goal?.name ?? '');
    final targetController = TextEditingController(
      text: goal == null ? '' : (goal.targetAmount / 100).toStringAsFixed(2),
    );
    final currentController = TextEditingController(
      text: goal == null ? '0' : (goal.currentAmount / 100).toStringAsFixed(2),
    );
    String? linkedWalletId = goal?.linkedWalletId;
    DateTime? deadline = goal?.deadline;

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
                goal == null ? '新建目标' : '编辑目标',
                style: Theme.of(sheetContext)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: '目标名称'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: targetController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: '目标金额',
                  prefixText: '¥ ',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: currentController,
                enabled: linkedWalletId == null,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: '当前已存',
                  prefixText: '¥ ',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String?>(
                initialValue: linkedWalletId,
                decoration: const InputDecoration(labelText: '进度来源（可选）'),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('手动填写进度'),
                  ),
                  ...store.wallets.map(
                    (wallet) => DropdownMenuItem<String?>(
                      value: wallet.id,
                      child: Text('跟踪 ${wallet.name}余额'),
                    ),
                  ),
                ],
                onChanged: (value) =>
                    setSheetState(() => linkedWalletId = value),
              ),
              if (linkedWalletId != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '当前进度会读取钱包余额，仅用于展示，不会冻结或隔离资金',
                    style: Theme.of(sheetContext).textTheme.bodySmall,
                  ),
                ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('目标日期（可选）'),
                subtitle: Text(deadline == null ? '未设置' : _date(deadline!)),
                trailing: deadline == null
                    ? const Icon(QingheIcons.calendar_today_outlined)
                    : IconButton(
                        tooltip: '清除日期',
                        onPressed: () => setSheetState(() => deadline = null),
                        icon: const Icon(QingheIcons.close),
                      ),
                onTap: () async {
                  final value = await showDatePicker(
                    context: sheetContext,
                    initialDate: deadline ?? DateTime.now(),
                    firstDate: DateTime.now().subtract(const Duration(days: 1)),
                    lastDate: DateTime(2100),
                  );
                  if (value != null) setSheetState(() => deadline = value);
                },
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  if (goal != null)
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
    final target = moneyFromYuan(targetController.text);
    final current = moneyFromYuan(currentController.text);
    nameController.dispose();
    targetController.dispose();
    currentController.dispose();

    if (result == 'delete' && goal != null) {
      await store.deleteGoal(goal.id);
      return;
    }
    if (result != 'save' || target <= 0) return;
    final next = Goal(
      id: goal?.id ?? newId(),
      name: name.isEmpty ? '未命名目标' : name,
      targetAmount: target,
      currentAmount: current,
      deadline: deadline,
      icon: goal?.icon ?? 'savings',
      color: goal?.color ?? 0xFF58B89A,
      linkedWalletId: linkedWalletId,
      autoTrackWallet: linkedWalletId != null,
    );
    if (goal == null) {
      await store.addGoal(next);
    } else {
      await store.updateGoal(next);
    }
  }

  static String _date(DateTime value) =>
      '${value.year}-${value.month.toString().padLeft(2, '0')}-'
      '${value.day.toString().padLeft(2, '0')}';
}
