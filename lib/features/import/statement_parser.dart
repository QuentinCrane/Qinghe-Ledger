import '../../models/entities.dart';
import 'statement_models.dart';

abstract final class StatementParser {
  static StatementParseResult parse(
    StatementFilePayload payload, {
    StatementSource expectedSource = StatementSource.auto,
  }) {
    if (payload.rows.isEmpty) {
      throw const FormatException('文件中没有可读取的表格内容。');
    }

    final source = expectedSource == StatementSource.auto
        ? _detectSource(payload.rows, payload.fileName)
        : expectedSource;
    if (source == StatementSource.auto) {
      throw const FormatException('无法识别为微信或支付宝流水，请确认下载的是个人对账文件。');
    }

    final headerIndex = _findHeader(payload.rows, source);
    if (headerIndex < 0) {
      throw FormatException('${source.label}文件中未找到交易明细表头。');
    }

    final header = payload.rows[headerIndex].map(_clean).toList();
    final index = <String, int>{
      for (var i = 0; i < header.length; i++) header[i]: i,
    };
    final rows = <ParsedStatementRow>[];
    for (var rowIndex = headerIndex + 1;
        rowIndex < payload.rows.length;
        rowIndex++) {
      final row = payload.rows[rowIndex];
      if (row.every((cell) => _clean(cell).isEmpty)) continue;
      final parsed = source == StatementSource.wechat
          ? _parseWechat(row, index)
          : _parseAlipay(row, index);
      if (parsed != null) rows.add(parsed);
    }

    if (rows.isEmpty) {
      throw const FormatException('找到了表头，但没有解析到任何交易记录。');
    }
    _excludeRefundsPairedWithClosedAlipayOrders(rows);

    return StatementParseResult(
      source: source,
      fileName: payload.fileName,
      rows: rows,
      headerRowIndex: headerIndex,
      summary: _readSummary(payload.rows.take(headerIndex).toList()),
    );
  }

  static StatementSource _detectSource(
    List<List<String>> rows,
    String fileName,
  ) {
    final joined = rows
        .take(30)
        .expand((row) => row)
        .map(_clean)
        .join('|');
    if (joined.contains('微信支付账单') ||
        joined.contains('微信支付账单明细') ||
        fileName.contains('微信')) {
      return StatementSource.wechat;
    }
    if (joined.contains('支付宝') ||
        joined.contains('支付宝支付科技有限公司') ||
        fileName.contains('支付宝')) {
      return StatementSource.alipay;
    }
    return StatementSource.auto;
  }

  static int _findHeader(List<List<String>> rows, StatementSource source) {
    for (var i = 0; i < rows.length; i++) {
      final normalized = rows[i].map(_clean).toList();
      if (source == StatementSource.wechat &&
          normalized.contains('交易时间') &&
          normalized.contains('交易类型') &&
          normalized.contains('交易对方') &&
          normalized.contains('收/支') &&
          normalized.any((cell) => cell.startsWith('金额'))) {
        return i;
      }
      if (source == StatementSource.alipay &&
          normalized.contains('交易时间') &&
          normalized.contains('交易分类') &&
          normalized.contains('交易对方') &&
          normalized.contains('收/支') &&
          normalized.contains('金额')) {
        return i;
      }
    }
    return -1;
  }

  static ParsedStatementRow? _parseWechat(
    List<String> row,
    Map<String, int> index,
  ) {
    final rawDirection = _value(row, index, '收/支');
    final transactionType = _value(row, index, '交易类型');
    final status = _value(row, index, '当前状态');
    final description = _value(row, index, '商品');
    final counterparty = _value(row, index, '交易对方');
    final amount = _parseAmount(
      _valueByPrefix(row, index, '金额'),
    );
    final refundSignal = _containsRefund('$transactionType|$status');
    final direction = switch (rawDirection) {
      '收入' => StatementDirection.income,
      '支出' => StatementDirection.expense,
      _ => refundSignal
          ? StatementDirection.income
          : StatementDirection.neutral,
    };
    // isRefund 表示“退款入账”，不是“原交易后来被退回”。微信会把两条都导出。
    final isRefund = direction == StatementDirection.income && refundSignal;
    // 微信会同时导出原消费/转账和对应的退款入账。原支出必须保留，
    // 后续由退款收入抵扣，才能让原始支出、退款与净支出三种口径都正确。
    final excluded = direction == StatementDirection.neutral;
    final validation = _validationMessage(
      date: _parseDate(_value(row, index, '交易时间')),
      amount: amount,
      status: status,
    );

    return ParsedStatementRow(
      source: StatementSource.wechat,
      date: _parseDate(_value(row, index, '交易时间')),
      direction: direction,
      amount: amount,
      transactionType: transactionType,
      counterparty: counterparty,
      description: description,
      paymentMethod: _value(row, index, '支付方式'),
      status: status,
      externalId: _value(row, index, '交易单号'),
      merchantOrderId: _value(row, index, '商户单号'),
      note: _value(row, index, '备注'),
      originalCategory: transactionType,
      suggestedCategoryId: _suggestCategory(
        sourceCategory: transactionType,
        text: '$counterparty|$description|$transactionType',
        direction: direction,
        isRefund: isRefund,
      ),
      isRefund: isRefund,
      excludeFromAnalytics: excluded,
      validationMessage: validation,
      selected: validation == null,
    );
  }

  static ParsedStatementRow? _parseAlipay(
    List<String> row,
    Map<String, int> index,
  ) {
    final rawDirection = _value(row, index, '收/支');
    final originalCategory = _value(row, index, '交易分类');
    final status = _value(row, index, '交易状态');
    final description = _value(row, index, '商品说明');
    final counterparty = _value(row, index, '交易对方');
    final amount = _parseAmount(_value(row, index, '金额'));
    final normalizedDirection = _normalizeAlipayDirection(rawDirection);
    final refundSignal = _isAlipayRefund(
      rawDirection: normalizedDirection,
      category: originalCategory,
      status: status,
      description: description,
    );
    final investmentIncomeSignal = _isAlipayInvestmentIncome(
      rawDirection: normalizedDirection,
      category: originalCategory,
      counterparty: counterparty,
      description: description,
      status: status,
    );
    // 支付宝会把余额宝收益发放标成“不计收支”。这些记录是真实新增收益，
    // 应作为投资收入；余额宝自动转入、账户互转等仍保持中性。
    // 原文件明确标记为支出时始终尊重原始方向，避免商品说明里包含
    // “退款保障”等文字时被误判为退款收入。
    final direction = switch (normalizedDirection) {
      '收入' => StatementDirection.income,
      '支出' => StatementDirection.expense,
      _ when refundSignal => StatementDirection.income,
      _ when investmentIncomeSignal => StatementDirection.income,
      _ => StatementDirection.neutral,
    };
    final isRefund = direction == StatementDirection.income && refundSignal;
    final excluded = direction == StatementDirection.neutral;
    final date = _parseDate(_value(row, index, '交易时间'));
    final validation = _validationMessage(
      date: date,
      amount: amount,
      status: status,
    );

    return ParsedStatementRow(
      source: StatementSource.alipay,
      date: date,
      direction: direction,
      amount: amount,
      transactionType: originalCategory,
      counterparty: counterparty,
      description: description,
      paymentMethod: _value(row, index, '收/付款方式'),
      status: status,
      externalId: _value(row, index, '交易订单号'),
      merchantOrderId: _value(row, index, '商家订单号'),
      note: _value(row, index, '备注'),
      originalCategory: originalCategory,
      suggestedCategoryId: normalizedDirection == '收入' && !isRefund
          ? _suggestExplicitAlipayIncomeCategory(originalCategory)
          : _suggestCategory(
              sourceCategory: originalCategory,
              text: '$counterparty|$description|$originalCategory',
              direction: direction,
              isRefund: isRefund,
            ),
      isRefund: isRefund,
      excludeFromAnalytics: excluded,
      validationMessage: validation,
      selected: validation == null,
    );
  }

  static String? _validationMessage({
    required DateTime? date,
    required int amount,
    required String status,
  }) {
    if (date == null) return '无法识别交易时间';
    if (amount <= 0) return '金额为 0 或无法识别';
    if (_hasInvalidStatus(status)) return '交易未成功：$status';
    return null;
  }

  static bool _hasInvalidStatus(String status) {
    const invalidKeywords = ['交易关闭', '支付失败', '交易失败', '已撤销'];
    return invalidKeywords.any(status.contains);
  }

  /// A closed Alipay order did not complete a payment. Some exports then add
  /// a refund-looking income row for the same order; importing that row alone
  /// falsely creates income, so the pair is skipped by default.
  static void _excludeRefundsPairedWithClosedAlipayOrders(
    List<ParsedStatementRow> rows,
  ) {
    final closedOrders = rows.where((row) {
      return row.source == StatementSource.alipay &&
          _clean(row.status).contains('交易关闭') &&
          row.amount > 0;
    }).toList(growable: false);
    if (closedOrders.isEmpty) return;

    for (final refund in rows.where((row) => row.isRefund)) {
      final paired = closedOrders.any(
        (closed) =>
            closed.amount == refund.amount &&
            _sameAlipayOrder(closed, refund),
      );
      if (paired) {
        refund.selected = false;
        refund.excludeFromImport = true;
      }
    }
  }

  static bool _sameAlipayOrder(
    ParsedStatementRow left,
    ParsedStatementRow right,
  ) {
    final leftMerchant = _clean(left.merchantOrderId);
    final rightMerchant = _clean(right.merchantOrderId);
    if (leftMerchant.isNotEmpty && rightMerchant.isNotEmpty) {
      return leftMerchant == rightMerchant;
    }

    final leftExternal = _clean(left.externalId);
    final rightExternal = _clean(right.externalId);
    if (leftExternal.isNotEmpty && leftExternal == rightExternal) return true;

    final leftCounterparty = _clean(left.counterparty);
    final rightCounterparty = _clean(right.counterparty);
    final leftDescription = _clean(left.description);
    final rightDescription = _clean(right.description);
    final leftDate = left.date;
    final rightDate = right.date;
    if (leftCounterparty.isNotEmpty &&
        leftCounterparty == rightCounterparty &&
        leftDate != null &&
        rightDate != null &&
        leftDate.difference(rightDate).abs() <= const Duration(days: 2)) {
      return true;
    }
    return leftDescription.isNotEmpty &&
        leftDescription == rightDescription &&
        leftDate != null &&
        rightDate != null &&
        leftDate.difference(rightDate).abs() <= const Duration(days: 7);
  }

  static String _normalizeAlipayDirection(String raw) => _clean(raw)
      .replaceAll(' ', '')
      .replaceAll('／', '/')
      .replaceAll('收支', '');

  static bool _isAlipayRefund({
    required String rawDirection,
    required String category,
    required String status,
    required String description,
  }) {
    if (rawDirection == '支出') return false;
    final normalizedCategory = _clean(category);
    final normalizedStatus = _clean(status);
    final normalizedDescription = _clean(description);
    return normalizedCategory == '退款' ||
        normalizedStatus.contains('退款成功') ||
        normalizedStatus.contains('已退款') ||
        normalizedDescription.startsWith('退款-') ||
        normalizedDescription.startsWith('退款：');
  }

  static bool _isAlipayInvestmentIncome({
    required String rawDirection,
    required String category,
    required String counterparty,
    required String description,
    required String status,
  }) {
    if (rawDirection == '收入') return true;
    if (rawDirection == '支出') return false;
    if (_hasInvalidStatus(status)) return false;
    final text = '${_clean(category)}|${_clean(counterparty)}|'
        '${_clean(description)}';
    final investmentContext = _containsAny(text, [
      '投资理财',
      '余额宝',
      '货币',
      '基金',
    ]);
    if (!investmentContext) return false;
    return _containsAny(text, [
      '收益发放',
      '收益到账',
      '收益结转',
      '利息发放',
      '利息到账',
      '分红发放',
      '分红到账',
    ]);
  }

  static String _suggestExplicitAlipayIncomeCategory(
    String sourceCategory,
  ) {
    final category = _clean(sourceCategory).toLowerCase();
    if (_containsAny(category, ['工资', '薪资', '薪酬'])) return 'salary';
    if (_containsAny(category, ['奖金', '奖励'])) return 'bonus';
    if (_containsAny(category, ['理财', '收益', '余额宝', '基金', '利息'])) {
      return 'investment';
    }
    if (_containsAny(category, ['兼职', '劳务', '稿费'])) return 'part_time';
    return 'other_income';
  }

  static String _suggestCategory({
    required String sourceCategory,
    required String text,
    required StatementDirection direction,
    required bool isRefund,
  }) {
    if (isRefund) return 'refund';
    if (direction == StatementDirection.neutral) return 'fund_transfer';
    final combined = '$sourceCategory|$text'.toLowerCase();
    if (direction == StatementDirection.income) {
      if (_containsAny(combined, ['工资', '薪资', '薪酬'])) return 'salary';
      if (_containsAny(combined, ['奖金', '奖励'])) return 'bonus';
      if (_containsAny(combined, ['理财', '收益', '余额宝', '基金', '利息'])) {
        return 'investment';
      }
      if (_containsAny(combined, ['兼职', '劳务', '稿费'])) return 'part_time';
      if (_containsAny(combined, ['礼金', '红包'])) return 'gift';
      return 'other_income';
    }

    if (_containsAny(combined, [
      '餐饮', '美食', '外卖', '饭', '餐厅', '小吃', '奶茶', '咖啡', '麦当劳',
      '喜茶', '蜜雪', '拉面', '猪脚饭', '窑鸡', '食堂', '点餐',
    ])) {
      return 'food';
    }
    if (_containsAny(combined, [
      '交通', '出行', '滴滴', '铁路', '火车', '公交', '地铁', '打车', '机票',
      '停车', '加油', '充电桩',
    ])) {
      return 'transport';
    }
    if (_containsAny(combined, [
      '淘宝', '天猫', '拼多多', '京东', '日用百货', '数码电器', '商超', '便利店',
      '购物', '电商', '手机壳', '充电宝',
    ])) {
      return 'shopping';
    }
    if (_containsAny(combined, [
      '文化休闲', '娱乐', '游戏', '电影', '视频', '会员', '小黑盒', 'steam',
      '演出', '音乐',
    ])) {
      return 'entertainment';
    }
    if (_containsAny(combined, [
      '教育培训', '教育', '学校', '大学', '考试', '书籍', '课程', '网课', '文具',
    ])) {
      return 'education';
    }
    if (_containsAny(combined, ['医疗健康', '医疗', '医院', '药房', '药店', '体检'])) {
      return 'medical';
    }
    if (_containsAny(combined, ['服饰装扮', '服饰', '衣服', '鞋', '口红', '美容美发'])) {
      return 'clothing';
    }
    if (_containsAny(combined, [
      '家居家装', '房租', '水费', '电费', '燃气', '物业', '生活缴费', '充值缴费',
    ])) {
      return 'housing';
    }
    if (_containsAny(combined, ['爱车养车', '汽车', '洗车', '养车'])) {
      return 'transport';
    }
    return 'other';
  }

  static bool _containsAny(String text, List<String> keywords) =>
      keywords.any(text.contains);

  static bool _containsRefund(String text) =>
      text.contains('退款') || text.contains('退还');

  static String _value(
    List<String> row,
    Map<String, int> index,
    String name,
  ) {
    final position = index[name];
    if (position == null || position < 0 || position >= row.length) return '';
    return _clean(row[position]);
  }

  static String _valueByPrefix(
    List<String> row,
    Map<String, int> index,
    String prefix,
  ) {
    for (final item in index.entries) {
      if (item.key.startsWith(prefix) && item.value < row.length) {
        return _clean(row[item.value]);
      }
    }
    return '';
  }

  static String _clean(String value) => value
      .replaceAll('\uFEFF', '')
      .replaceAll('\t', '')
      .replaceAll('\r', '')
      .trim();

  static int _parseAmount(String raw) {
    final cleaned = _clean(raw)
        .replaceAll('¥', '')
        .replaceAll('￥', '')
        .replaceAll(',', '')
        .replaceAll(RegExp(r'[^0-9.\-]'), '');
    return moneyFromYuan(cleaned);
  }

  static DateTime? _parseDate(String raw) {
    final value = _clean(raw);
    if (value.isEmpty) return null;

    final numeric = double.tryParse(value);
    if (numeric != null && numeric > 20000 && numeric < 100000) {
      final milliseconds = (numeric * Duration.millisecondsPerDay).round();
      return DateTime(1899, 12, 30).add(Duration(milliseconds: milliseconds));
    }

    final normalized = value
        .replaceAll('/', '-')
        .replaceFirst(RegExp(r'\s+'), 'T');
    final direct = DateTime.tryParse(normalized);
    if (direct != null) return direct;

    final match = RegExp(
      r'^(\d{4})[-/](\d{1,2})[-/](\d{1,2})\s+(\d{1,2}):(\d{1,2})(?::(\d{1,2}))?$',
    ).firstMatch(value);
    if (match == null) return null;
    return DateTime(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
      int.parse(match.group(4)!),
      int.parse(match.group(5)!),
      int.tryParse(match.group(6) ?? '') ?? 0,
    );
  }

  static Map<String, String> _readSummary(List<List<String>> rows) {
    final result = <String, String>{};
    for (final row in rows) {
      final text = row.map(_clean).where((cell) => cell.isNotEmpty).join(' ');
      if (text.isEmpty) continue;
      if (text.contains('起始时间')) result['range'] = text;
      if (text.startsWith('共')) result['count'] = text;
      if (text.startsWith('收入：')) result['income'] = text;
      if (text.startsWith('支出：')) result['expense'] = text;
      if (text.startsWith('中性交易：') || text.startsWith('不计收支：')) {
        result['neutral'] = text;
      }
    }
    return result;
  }
}
