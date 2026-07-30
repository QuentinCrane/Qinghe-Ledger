part of '../deep_dive_page.dart';

class _BehaviorSection extends StatelessWidget {
  const _BehaviorSection({required this.snapshot, required this.store});

  final DeepDiveSnapshot snapshot;
  final LedgerStore store;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader('每日收支柱状图'),
        GlassPanel(
          child: DailySpendingBarChart(
            days: _heatmapFromEntries(snapshot.entries),
            height: 210,
          ),
        ),
        const SectionHeader('星期分布'),
        _DistributionColumns(items: snapshot.weekdays),
        const SectionHeader('时段分布'),
        _DistributionCard(items: snapshot.dayParts),
        const SectionHeader('标签交叉分析'),
        Text(
          '标签允许交叉，一笔支出可同时计入多个标签；标签金额合计不代表资金构成，也不会等于总支出。',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        _NamedAmountList(
          items: snapshot.tags,
          emptyText: '暂无标签数据，可在记账时添加标签',
        ),
        const SectionHeader('重复消费模式'),
        _RecurringList(items: snapshot.recurringPatterns),
        const SectionHeader('异常大额流水'),
        _OutlierList(
          items: snapshot.outliers,
          categoryName: (id) => store.categoryById(id)?.name ?? '未知分类',
        ),
      ],
    );
  }
}

class _RiskSection extends StatelessWidget {
  const _RiskSection({required this.snapshot, required this.store});

  final DeepDiveSnapshot snapshot;
  final LedgerStore store;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader('待报销账龄'),
        _AgingCard(items: snapshot.reimbursementAging),
        const SectionHeader('最早待报销流水'),
        if (snapshot.pendingReimbursements.isEmpty)
          const EmptyState(
            icon: QingheIcons.verified_outlined,
            title: '没有待报销款项',
            message: '所有报销都已经处理完成。',
          )
        else
          GlassPanel(
            padding: EdgeInsets.zero,
            child: Column(
              children: snapshot.pendingReimbursements.take(8).map((entry) {
                final category = store.categoryById(entry.categoryId);
                final age =
                    max(0, DateTime.now().difference(entry.date).inDays);
                return ListTile(
                  leading: Icon(iconFromName(category?.icon ?? 'receipt')),
                  title: Text(
                    entry.description.trim().isEmpty
                        ? category?.name ?? '待报销支出'
                        : entry.description,
                  ),
                  subtitle: Text('$age 天 · ${_date(entry.date)}'),
                  trailing: Text(
                    moneyText(entry.reimbursementRemaining),
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                );
              }).toList(),
            ),
          ),
        const SectionHeader('预算风险预测'),
        _BudgetRiskList(items: snapshot.budgetRisks),
      ],
    );
  }
}

class _QualitySection extends StatelessWidget {
  const _QualitySection({required this.snapshot});

  final DeepDiveSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final issueCount = snapshot.dataQuality.fold<int>(
      0,
      (sum, item) => sum + item.count,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GlassPanel(
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: (issueCount == 0
                        ? AnalyticsPalette.positive
                        : AnalyticsPalette.warning)
                    .withValues(alpha: .14),
                child: Icon(
                  issueCount == 0
                      ? QingheIcons.verified_rounded
                      : QingheIcons.data_exploration_rounded,
                  color: issueCount == 0
                      ? AnalyticsPalette.positive
                      : AnalyticsPalette.warning,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      issueCount == 0 ? '数据记录完整' : '发现 $issueCount 个可改进点',
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                    const Text('这里不自动修改流水，只提示可能影响统计可信度的记录。'),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SectionHeader('数据质量检查'),
        GlassPanel(
          padding: EdgeInsets.zero,
          child: Column(
            children: snapshot.dataQuality.map((item) {
              return ListTile(
                leading: CircleAvatar(
                  radius: 17,
                  child: Text('${item.count}'),
                ),
                title: Text(
                  item.label,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(item.detail),
                trailing: Icon(
                  item.count == 0
                      ? QingheIcons.check_circle_outline
                      : QingheIcons.info_outline,
                ),
              );
            }).toList(),
          ),
        ),
        const SectionHeader('指标解释'),
        const GlassPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Definition(
                title: '净支出',
                detail: '原始支出减去已到账报销金额，用于预算占用和实际负担分析。',
              ),
              _Definition(
                title: '波动系数',
                detail: '单笔支出的标准差除以平均值，越高表示消费金额越不稳定。',
              ),
              _Definition(
                title: '异常大额',
                detail: '使用四分位距识别明显高于常规分布的支出，仅作为复核提示。',
              ),
              _Definition(
                title: '预算预测',
                detail: '按已过去天数的平均消耗速度，外推至预算周期结束。',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

List<HeatmapDay> _heatmapFromEntries(List<LedgerEntry> entries) {
  if (entries.isEmpty) return const <HeatmapDay>[];
  final byDate = <DateTime, List<LedgerEntry>>{};
  for (final entry in entries) {
    final day = DateTime(entry.date.year, entry.date.month, entry.date.day);
    byDate.putIfAbsent(day, () => <LedgerEntry>[]).add(entry);
  }
  final days = byDate.keys.toList()..sort();
  return days.map((day) {
    final values = byDate[day]!;
    var expense = 0;
    var income = 0;
    for (final entry in values) {
      if (entry.type == EntryType.expense) {
        expense += entry.amount;
      } else if (!entry.isRefund) {
        income += entry.amount;
      }
    }
    return HeatmapDay(
      date: day,
      expense: expense,
      income: income,
      count: values.length,
    );
  }).toList(growable: false);
}

class _CompositionStrip extends StatelessWidget {
  const _CompositionStrip({required this.items, required this.emptyText});

  final List<NamedAmount> items;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return GlassPanel(child: Center(child: Text(emptyText)));
    final total = items.fold<int>(0, (sum, item) => sum + item.amount);
    final colors = AnalyticsPalette.categories;
    return GlassPanel(
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: SizedBox(
              height: 18,
              child: Row(
                children: List.generate(items.length, (index) {
                  final item = items[index];
                  return Expanded(
                    flex: max(1, item.amount),
                    child: ColoredBox(color: colors[index % colors.length]),
                  );
                }),
              ),
            ),
          ),
          const SizedBox(height: 8),
          ...List.generate(items.length, (index) {
            final item = items[index];
            final share = total <= 0 ? 0.0 : item.amount / total;
            return Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: colors[index % colors.length],
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(item.label)),
                  Text('${(share * 100).toStringAsFixed(1)}%'),
                  const SizedBox(width: 8),
                  Text(
                    moneyText(item.amount),
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _DistributionColumns extends StatelessWidget {
  const _DistributionColumns({required this.items});

  final List<DistributionBucket> items;

  @override
  Widget build(BuildContext context) {
    final maximum = max(
      1,
      items.fold<int>(0, (value, item) => max(value, item.amount)),
    );
    return GlassPanel(
      child: SizedBox(
        height: 190,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: items.map((item) {
            final ratio = item.amount / maximum;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text('${item.count}',
                        style: Theme.of(context).textTheme.labelSmall),
                    const SizedBox(height: 5),
                    Container(
                      width: 5,
                      height: 18 + 88 * ratio,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                    Transform.translate(
                      offset: const Offset(0, -3),
                      child: Container(
                        width: 13,
                        height: 13,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primary,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Theme.of(context)
                                .colorScheme
                                .surfaceContainerLowest,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(item.label,
                        style: Theme.of(context).textTheme.labelSmall),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _NamedAmountList extends StatelessWidget {
  const _NamedAmountList({required this.items, required this.emptyText});

  final List<NamedAmount> items;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return GlassPanel(child: Center(child: Text(emptyText)));
    }
    final maximum = max(1, items.first.amount);
    return GlassPanel(
      child: Column(
        children: items.take(10).map((item) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.label,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                    Text('${item.count}笔 · ${moneyText(item.amount)}'),
                  ],
                ),
                const SizedBox(height: 7),
                ProgressBar(value: item.amount / maximum),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _DistributionCard extends StatelessWidget {
  const _DistributionCard({required this.items});

  final List<DistributionBucket> items;

  @override
  Widget build(BuildContext context) {
    final maximum = max(
      1,
      items.fold<int>(0, (value, item) => max(value, item.amount)),
    );
    return GlassPanel(
      child: Column(
        children: items.map((item) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 13),
            child: Row(
              children: [
                SizedBox(width: 82, child: Text(item.label)),
                Expanded(child: ProgressBar(value: item.amount / maximum)),
                const SizedBox(width: 10),
                SizedBox(
                  width: 96,
                  child: Text(
                    '${moneyText(item.amount)} · ${item.count}笔',
                    textAlign: TextAlign.end,
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _RecurringList extends StatelessWidget {
  const _RecurringList({required this.items});

  final List<RecurringPattern> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const GlassPanel(child: Center(child: Text('尚未识别到重复消费模式')));
    }
    return GlassPanel(
      padding: EdgeInsets.zero,
      child: Column(
        children: items.map((item) {
          final interval = item.intervalDays < 1
              ? '同日多次'
              : '约每 ${item.intervalDays.toStringAsFixed(0)} 天';
          return ListTile(
            leading: const Icon(QingheIcons.repeat_rounded),
            title: Text(
              item.description,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
                '$interval · ${item.count} 次 · 均值 ${moneyText(item.average)}'),
            trailing: Text(
              moneyText(item.total),
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _OutlierList extends StatelessWidget {
  const _OutlierList({required this.items, required this.categoryName});

  final List<OutlierTransaction> items;
  final String Function(String) categoryName;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const GlassPanel(child: Center(child: Text('没有检测到明显异常的大额流水')));
    }
    return GlassPanel(
      padding: EdgeInsets.zero,
      child: Column(
        children: items.map((item) {
          final entry = item.entry;
          return ListTile(
            leading: const Icon(QingheIcons.priority_high_rounded),
            title: Text(
              entry.description.trim().isEmpty
                  ? categoryName(entry.categoryId)
                  : entry.description,
            ),
            subtitle: Text(
              '${categoryName(entry.categoryId)} · ${_date(entry.date)} · '
              '约为中位数 ${item.multiplier.toStringAsFixed(1)} 倍',
            ),
            trailing: Text(
              moneyText(entry.amount),
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
                fontWeight: FontWeight.w900,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _AgingCard extends StatelessWidget {
  const _AgingCard({required this.items});

  final List<ReimbursementAging> items;

  @override
  Widget build(BuildContext context) {
    final maximum = max(
      1,
      items.fold<int>(0, (value, item) => max(value, item.amount)),
    );
    return GlassPanel(
      child: Column(
        children: items.map((item) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 13),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: Text(item.label)),
                    Text('${item.count}笔 · ${moneyText(item.amount)}'),
                  ],
                ),
                const SizedBox(height: 6),
                ProgressBar(value: item.amount / maximum),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _BudgetRiskList extends StatelessWidget {
  const _BudgetRiskList({required this.items});

  final List<BudgetRiskItem> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const GlassPanel(child: Center(child: Text('暂无进行中的预算')));
    }
    return Column(
      children: items.map((item) {
        final danger = item.forecastRatio >= 1;
        final color = danger
            ? Theme.of(context).colorScheme.error
            : item.forecastRatio >= .85
                ? AnalyticsPalette.warning
                : AnalyticsPalette.positive;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: GlassPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.budget.name,
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: .12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        item.riskLabel,
                        style: TextStyle(
                            color: color, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ProgressBar(value: item.utilization.clamp(0.0, 1.0)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: Text('已用 ${moneyText(item.spent)}')),
                    Text(
                      '预测 ${moneyText(item.forecast)} · ${item.forecastMethod}',
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '时间进度 ${(item.elapsedRatio * 100).toStringAsFixed(0)}% · '
                  '预算使用 ${(item.utilization * 100).toStringAsFixed(0)}%',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _TopTransactions extends StatelessWidget {
  const _TopTransactions({required this.entries, required this.categoryName});

  final List<LedgerEntry> entries;
  final String Function(String) categoryName;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return const GlassPanel(child: Center(child: Text('暂无支出流水')));
    }
    return GlassPanel(
      padding: EdgeInsets.zero,
      child: Column(
        children: entries.take(8).map((entry) {
          return ListTile(
            leading: const Icon(QingheIcons.receipt_long_outlined),
            title: Text(
              entry.description.trim().isEmpty
                  ? categoryName(entry.categoryId)
                  : entry.description,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
                '${categoryName(entry.categoryId)} · ${_date(entry.date)}'),
            trailing: Text(
              moneyText(entry.amount),
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _Definition extends StatelessWidget {
  const _Definition({required this.title, required this.detail});

  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
          const SizedBox(height: 3),
          Text(detail),
        ],
      ),
    );
  }
}

String _date(DateTime value) =>
    '${value.year}-${value.month.toString().padLeft(2, '0')}-'
    '${value.day.toString().padLeft(2, '0')}';
