import 'package:flutter/widgets.dart';

/// A deliberately small, embedded subset of Phosphor Icons 2.1.
///
/// Glyphs are generated from the user-supplied Phosphor font archive. The app
/// does not depend on a runtime icon package and does not ship the unrelated
/// 1,400+ upstream glyphs. See `assets/fonts/ICON_SUBSET_MANIFEST.json`.
abstract final class QingheIcons {
  static const String regularFamily = 'QinghePhosphorRegular';
  static const String boldFamily = 'QinghePhosphorBold';
  static const String fillFamily = 'QinghePhosphorFill';
  /// Phosphor `plus` (bold).
  static const IconData add = IconData(0xe3d4, fontFamily: boldFamily);
  /// Phosphor `plus-circle` (regular).
  static const IconData addCircle = IconData(0xe3d6, fontFamily: regularFamily);
  /// Phosphor `wallet` (regular).
  static const IconData alipay = IconData(0xe68a, fontFamily: regularFamily);
  /// Phosphor `chart-bar` (regular).
  static const IconData analytics = IconData(0xe150, fontFamily: regularFamily);
  /// Phosphor `chart-bar` (fill).
  static const IconData analyticsSelected = IconData(0xe150, fontFamily: fillFamily);
  /// Phosphor `android-logo` (regular).
  static const IconData android = IconData(0xe008, fontFamily: regularFamily);
  /// Phosphor `circle-notch` (regular).
  static const IconData animation = IconData(0xeb44, fontFamily: regularFamily);
  /// Phosphor `app-window` (regular).
  static const IconData appIcon = IconData(0xe5da, fontFamily: regularFamily);
  /// Phosphor `archive` (regular).
  static const IconData archive = IconData(0xe00c, fontFamily: regularFamily);
  /// Phosphor `arrow-down-left` (bold).
  static const IconData arrowDownLeft = IconData(0xe040, fontFamily: boldFamily, matchTextDirection: true);
  /// Phosphor `arrow-right` (bold).
  static const IconData arrowRight = IconData(0xe06c, fontFamily: boldFamily, matchTextDirection: true);
  /// Phosphor `arrow-up` (bold).
  static const IconData arrowUp = IconData(0xe08e, fontFamily: boldFamily);
  /// Phosphor `arrow-up-right` (bold).
  static const IconData arrowUpRight = IconData(0xe092, fontFamily: boldFamily, matchTextDirection: true);
  /// Phosphor `caret-left` (bold).
  static const IconData back = IconData(0xe138, fontFamily: boldFamily, matchTextDirection: true);
  /// Phosphor `bank` (regular).
  static const IconData bank = IconData(0xe0b4, fontFamily: regularFamily);
  /// Phosphor `flower` (regular).
  static const IconData beauty = IconData(0xe75e, fontFamily: regularFamily);
  /// Phosphor `bed` (regular).
  static const IconData bed = IconData(0xe0cc, fontFamily: regularFamily);
  /// Phosphor `bicycle` (regular).
  static const IconData bicycle = IconData(0xe0d6, fontFamily: regularFamily);
  /// Phosphor `books` (regular).
  static const IconData books = IconData(0xe758, fontFamily: regularFamily);
  /// Phosphor `brain` (regular).
  static const IconData brain = IconData(0xe74e, fontFamily: regularFamily);
  /// Phosphor `calculator` (regular).
  static const IconData calculator = IconData(0xe538, fontFamily: regularFamily);
  /// Phosphor `calendar-dots` (regular).
  static const IconData calendar = IconData(0xe7b4, fontFamily: regularFamily);
  /// Phosphor `calendar-check` (regular).
  static const IconData calendarCheck = IconData(0xe712, fontFamily: regularFamily);
  /// Phosphor `calendar-x` (regular).
  static const IconData calendarX = IconData(0xe10c, fontFamily: regularFamily);
  /// Phosphor `camera` (regular).
  static const IconData camera = IconData(0xe10e, fontFamily: regularFamily);
  /// Phosphor `car` (regular).
  static const IconData car = IconData(0xe112, fontFamily: regularFamily);
  /// Phosphor `cash-register` (regular).
  static const IconData cashRegister = IconData(0xed80, fontFamily: regularFamily);
  /// Phosphor `shapes` (regular).
  static const IconData category = IconData(0xec5e, fontFamily: regularFamily);
  /// Phosphor `chart-line` (regular).
  static const IconData chartLine = IconData(0xe154, fontFamily: regularFamily);
  /// Phosphor `check-circle` (bold).
  static const IconData check = IconData(0xe184, fontFamily: boldFamily);
  /// Phosphor `checks` (regular).
  static const IconData checks = IconData(0xe53a, fontFamily: regularFamily);
  /// Phosphor `clock` (regular).
  static const IconData clock = IconData(0xe19a, fontFamily: regularFamily);
  /// Phosphor `x` (bold).
  static const IconData closeIcon = IconData(0xe4f6, fontFamily: boldFamily);
  /// Phosphor `t-shirt` (regular).
  static const IconData clothing = IconData(0xe670, fontFamily: regularFamily);
  /// Phosphor `code` (regular).
  static const IconData code = IconData(0xe1bc, fontFamily: regularFamily);
  /// Phosphor `coffee` (regular).
  static const IconData coffee = IconData(0xe1c2, fontFamily: regularFamily);
  /// Phosphor `coins` (regular).
  static const IconData coins = IconData(0xe78e, fontFamily: regularFamily);
  /// Phosphor `copy` (regular).
  static const IconData copy = IconData(0xe1ca, fontFamily: regularFamily);
  /// Phosphor `file-csv` (regular).
  static const IconData csv = IconData(0xeb1c, fontFamily: regularFamily);
  /// Phosphor `currency-cny` (regular).
  static const IconData currency = IconData(0xe54e, fontFamily: regularFamily);
  /// Phosphor `currency-circle-dollar` (regular).
  static const IconData currencyExchange = IconData(0xe54c, fontFamily: regularFamily);
  /// Phosphor `squares-four` (regular).
  static const IconData dashboard = IconData(0xe464, fontFamily: regularFamily);
  /// Phosphor `database` (regular).
  static const IconData database = IconData(0xe1de, fontFamily: regularFamily);
  /// Phosphor `trash` (regular).
  static const IconData delete = IconData(0xe4a6, fontFamily: regularFamily);
  /// Phosphor `rows` (regular).
  static const IconData density = IconData(0xe5a2, fontFamily: regularFamily);
  /// Phosphor `chart-donut` (regular).
  static const IconData donut = IconData(0xeaa6, fontFamily: regularFamily);
  /// Phosphor `download-simple` (regular).
  static const IconData download = IconData(0xe20c, fontFamily: regularFamily);
  /// Phosphor `pencil-simple` (regular).
  static const IconData edit = IconData(0xe3b4, fontFamily: regularFamily);
  /// Phosphor `graduation-cap` (regular).
  static const IconData education = IconData(0xe62c, fontFamily: regularFamily);
  /// Phosphor `game-controller` (regular).
  static const IconData entertainment = IconData(0xe26e, fontFamily: regularFamily);
  /// Phosphor `warning-circle` (regular).
  static const IconData error = IconData(0xe4e2, fontFamily: regularFamily);
  /// Phosphor `arrow-up` (bold).
  static const IconData expense = IconData(0xe08e, fontFamily: boldFamily);
  /// Phosphor `users-three` (regular).
  static const IconData family = IconData(0xe68e, fontFamily: regularFamily);
  /// Phosphor `funnel` (regular).
  static const IconData filter = IconData(0xe266, fontFamily: regularFamily);
  /// Phosphor `fork-knife` (regular).
  static const IconData food = IconData(0xe262, fontFamily: regularFamily);
  /// Phosphor `gauge` (regular).
  static const IconData gauge = IconData(0xe628, fontFamily: regularFamily);
  /// Phosphor `gift` (regular).
  static const IconData gift = IconData(0xe276, fontFamily: regularFamily);
  /// Phosphor `globe-hemisphere-east` (regular).
  static const IconData globe = IconData(0xe28a, fontFamily: regularFamily);
  /// Phosphor `heartbeat` (regular).
  static const IconData health = IconData(0xe2ac, fontFamily: regularFamily);
  /// Phosphor `heart` (regular).
  static const IconData heart = IconData(0xe2a8, fontFamily: regularFamily);
  /// Phosphor `house` (regular).
  static const IconData home = IconData(0xe2c2, fontFamily: regularFamily);
  /// Phosphor `house` (fill).
  static const IconData homeSelected = IconData(0xe2c2, fontFamily: fillFamily);
  /// Phosphor `house-line` (regular).
  static const IconData housing = IconData(0xe2c4, fontFamily: regularFamily);
  /// Phosphor `arrow-down` (bold).
  static const IconData income = IconData(0xe03e, fontFamily: boldFamily);
  /// Phosphor `info` (regular).
  static const IconData info = IconData(0xe2ce, fontFamily: regularFamily);
  /// Phosphor `laptop` (regular).
  static const IconData laptop = IconData(0xe586, fontFamily: regularFamily);
  /// Phosphor `stack` (regular).
  static const IconData layers = IconData(0xe466, fontFamily: regularFamily);
  /// Phosphor `leaf` (regular).
  static const IconData leaf = IconData(0xe2da, fontFamily: regularFamily);
  /// Phosphor `lightbulb` (regular).
  static const IconData lightbulb = IconData(0xe2dc, fontFamily: regularFamily);
  /// Phosphor `list-checks` (regular).
  static const IconData listChecks = IconData(0xeadc, fontFamily: regularFamily);
  /// Phosphor `lock` (regular).
  static const IconData lock = IconData(0xe2fa, fontFamily: regularFamily);
  /// Phosphor `flower-lotus` (regular).
  static const IconData lotus = IconData(0xe6cc, fontFamily: regularFamily);
  /// Phosphor `first-aid` (regular).
  static const IconData medical = IconData(0xe56e, fontFamily: regularFamily);
  /// Phosphor `moon-stars` (regular).
  static const IconData moon = IconData(0xe58e, fontFamily: regularFamily);
  /// Phosphor `dots-three` (regular).
  static const IconData more = IconData(0xe1fe, fontFamily: regularFamily);
  /// Phosphor `music-notes` (regular).
  static const IconData music = IconData(0xe340, fontFamily: regularFamily);
  /// Phosphor `caret-right` (bold).
  static const IconData next = IconData(0xe13a, fontFamily: boldFamily, matchTextDirection: true);
  /// Phosphor `caret-right` (bold).
  static const IconData next_rounded = IconData(0xe13a, fontFamily: boldFamily, matchTextDirection: true);
  /// Phosphor `note-pencil` (regular).
  static const IconData noteEdit = IconData(0xe34c, fontFamily: regularFamily);
  /// Phosphor `package` (regular).
  static const IconData package = IconData(0xe390, fontFamily: regularFamily);
  /// Phosphor `palette` (regular).
  static const IconData palette = IconData(0xe6c8, fontFamily: regularFamily);
  /// Phosphor `money` (regular).
  static const IconData payment = IconData(0xe588, fontFamily: regularFamily);
  /// Phosphor `user-circle` (regular).
  static const IconData person = IconData(0xe4c4, fontFamily: regularFamily);
  /// Phosphor `paw-print` (regular).
  static const IconData pet = IconData(0xe648, fontFamily: regularFamily);
  /// Phosphor `device-mobile` (regular).
  static const IconData phone = IconData(0xe1e0, fontFamily: regularFamily);
  /// Phosphor `chart-pie` (regular).
  static const IconData pie = IconData(0xe158, fontFamily: regularFamily);
  /// Phosphor `sliders-horizontal` (regular).
  static const IconData preferences = IconData(0xe434, fontFamily: regularFamily);
  /// Phosphor `eye` (regular).
  static const IconData preview = IconData(0xe220, fontFamily: regularFamily);
  /// Phosphor `eye-slash` (regular).
  static const IconData privacy = IconData(0xe224, fontFamily: regularFamily);
  /// Phosphor `wrench` (regular).
  static const IconData repair = IconData(0xe5d4, fontFamily: regularFamily);
  /// Phosphor `repeat` (regular).
  static const IconData repeat = IconData(0xe3f6, fontFamily: regularFamily);
  /// Phosphor `file-text` (regular).
  static const IconData report = IconData(0xe23a, fontFamily: regularFamily);
  /// Phosphor `floppy-disk` (regular).
  static const IconData save = IconData(0xe248, fontFamily: regularFamily);
  /// Phosphor `piggy-bank` (regular).
  static const IconData savings = IconData(0xea04, fontFamily: regularFamily);
  /// Phosphor `scales` (regular).
  static const IconData scales = IconData(0xe750, fontFamily: regularFamily);
  /// Phosphor `magnifying-glass` (regular).
  static const IconData search = IconData(0xe30c, fontFamily: regularFamily);
  /// Phosphor `sliders-horizontal` (regular).
  static const IconData settings = IconData(0xe434, fontFamily: regularFamily);
  /// Phosphor `sliders-horizontal` (fill).
  static const IconData settingsSelected = IconData(0xe434, fontFamily: fillFamily);
  /// Phosphor `shield-check` (regular).
  static const IconData shield = IconData(0xe40c, fontFamily: regularFamily);
  /// Phosphor `shopping-bag` (regular).
  static const IconData shopping = IconData(0xe416, fontFamily: regularFamily);
  /// Phosphor `sort-ascending` (regular).
  static const IconData sort = IconData(0xe444, fontFamily: regularFamily);
  /// Phosphor `speaker-high` (regular).
  static const IconData sound = IconData(0xe44a, fontFamily: regularFamily);
  /// Phosphor `sparkle` (regular).
  static const IconData sparkle = IconData(0xe6a2, fontFamily: regularFamily);
  /// Phosphor `tag` (regular).
  static const IconData tag = IconData(0xe478, fontFamily: regularFamily);
  /// Phosphor `target` (regular).
  static const IconData target = IconData(0xe47c, fontFamily: regularFamily);
  /// Phosphor `layout` (regular).
  static const IconData template = IconData(0xe6d6, fontFamily: regularFamily);
  /// Phosphor `text-t` (regular).
  static const IconData text = IconData(0xe48a, fontFamily: regularFamily);
  /// Phosphor `hands-clapping` (regular).
  static const IconData thanks = IconData(0xe6a0, fontFamily: regularFamily);
  /// Phosphor `receipt` (regular).
  static const IconData transactions = IconData(0xe3ec, fontFamily: regularFamily);
  /// Phosphor `receipt` (fill).
  static const IconData transactionsSelected = IconData(0xe3ec, fontFamily: fillFamily);
  /// Phosphor `arrows-left-right` (regular).
  static const IconData transfer = IconData(0xe0a0, fontFamily: regularFamily, matchTextDirection: true);
  /// Phosphor `bus` (regular).
  static const IconData transport = IconData(0xe106, fontFamily: regularFamily);
  /// Phosphor `airplane-tilt` (regular).
  static const IconData travel = IconData(0xe5d6, fontFamily: regularFamily);
  /// Phosphor `chart-line-up` (regular).
  static const IconData trend = IconData(0xe156, fontFamily: regularFamily);
  /// Phosphor `trend-down` (regular).
  static const IconData trendDown = IconData(0xe4ac, fontFamily: regularFamily);
  /// Phosphor `trend-up` (regular).
  static const IconData trendUp = IconData(0xe4ae, fontFamily: regularFamily);
  /// Phosphor `arrow-counter-clockwise` (regular).
  static const IconData undo = IconData(0xe038, fontFamily: regularFamily);
  /// Phosphor `upload-simple` (bold).
  static const IconData upload = IconData(0xe4c0, fontFamily: boldFamily);
  /// Phosphor `lightning` (regular).
  static const IconData utilities = IconData(0xe2de, fontFamily: regularFamily);
  /// Phosphor `seal-check` (regular).
  static const IconData verified = IconData(0xe606, fontFamily: regularFamily);
  /// Phosphor `wallet` (regular).
  static const IconData wallet = IconData(0xe68a, fontFamily: regularFamily);
  /// Phosphor `wallet` (fill).
  static const IconData walletSelected = IconData(0xe68a, fontFamily: fillFamily);
  /// Phosphor `warning` (regular).
  static const IconData warning = IconData(0xe4e0, fontFamily: regularFamily);
  /// Phosphor `wave-sine` (regular).
  static const IconData wave = IconData(0xea9a, fontFamily: regularFamily);
  /// Phosphor `chat-circle-dots` (regular).
  static const IconData wechat = IconData(0xe16c, fontFamily: regularFamily);
  /// Phosphor `person-simple-tai-chi` (regular).
  static const IconData wellbeing = IconData(0xed5c, fontFamily: regularFamily);
  /// Phosphor `briefcase` (regular).
  static const IconData work = IconData(0xe0ee, fontFamily: regularFamily);
  /// Phosphor `file-xls` (regular).
  static const IconData xlsx = IconData(0xeb22, fontFamily: regularFamily);
  static const IconData account_balance_wallet = wallet;
  static const IconData account_balance_wallet_outlined = wallet;
  static const IconData add_chart_rounded = analytics;
  static const IconData add_rounded = add;
  static const IconData android_rounded = android;
  static const IconData animation_outlined = animation;
  static const IconData arrow_forward_rounded = arrowRight;
  static const IconData arrow_upward_rounded = arrowUp;
  static const IconData assessment_outlined = analytics;
  static const IconData auto_awesome_rounded = sparkle;
  static const IconData auto_graph_rounded = chartLine;
  static const IconData balance_outlined = scales;
  static const IconData balance_rounded = scales;
  static const IconData blur_on_rounded = animation;
  static const IconData bolt_rounded = utilities;
  static const IconData build_circle_outlined = repair;
  static const IconData business_center_outlined = work;
  static const IconData calculate_outlined = calculator;
  static const IconData calendar_month_outlined = calendar;
  static const IconData calendar_today_outlined = calendar;
  static const IconData category_outlined = category;
  static const IconData chat_bubble_outline_rounded = wechat;
  static const IconData check_circle_outline = check;
  static const IconData check_circle_outline_rounded = check;
  static const IconData check_rounded = check;
  static const IconData chevron_left = back;
  static const IconData chevron_left_rounded = back;
  static const IconData chevron_right = next;
  static const IconData chevron_right_rounded = next;
  static const IconData clear_rounded = closeIcon;
  static const IconData close = closeIcon;
  static const IconData compare_arrows_rounded = transfer;
  static const IconData content_copy_outlined = copy;
  static const IconData copy_all_outlined = copy;
  static const IconData currency_exchange_rounded = currencyExchange;
  static const IconData dashboard_customize_outlined = dashboard;
  static const IconData data_exploration_rounded = chartLine;
  static const IconData date_range_outlined = calendar;
  static const IconData delete_forever_outlined = delete;
  static const IconData delete_outline = delete;
  static const IconData description_outlined = report;
  static const IconData done_all = checks;
  static const IconData donut_large_rounded = donut;
  static const IconData eco_rounded = leaf;
  static const IconData edit_note_rounded = noteEdit;
  static const IconData error_outline_rounded = error;
  static const IconData event_available_outlined = calendarCheck;
  static const IconData event_available_rounded = calendarCheck;
  static const IconData event_busy_outlined = calendarX;
  static const IconData file_download_outlined = download;
  static const IconData file_upload_outlined = upload;
  static const IconData filter_alt_outlined = filter;
  static const IconData flutter_dash_rounded = code;
  static const IconData health_and_safety_outlined = shield;
  static const IconData info_outline = info;
  static const IconData inventory_2_outlined = package;
  static const IconData lightbulb_outline_rounded = lightbulb;
  static const IconData lock_outline_rounded = lock;
  static const IconData money_outlined = payment;
  static const IconData monitor_heart_outlined = health;
  static const IconData motion_photos_off_outlined = animation;
  static const IconData multiline_chart_rounded = chartLine;
  static const IconData north_east = arrowUpRight;
  static const IconData north_east_rounded = arrowUpRight;
  static const IconData pie_chart_outline = pie;
  static const IconData playlist_add_check_rounded = listChecks;
  static const IconData point_of_sale_rounded = cashRegister;
  static const IconData preview_rounded = preview;
  static const IconData priority_high_rounded = warning;
  static const IconData psychology_alt_outlined = brain;
  static const IconData receipt_long_outlined = transactions;
  static const IconData repeat_rounded = repeat;
  static const IconData replay_rounded = undo;
  static const IconData request_quote_outlined = report;
  static const IconData restart_alt_rounded = undo;
  static const IconData save_outlined = save;
  static const IconData savings_outlined = savings;
  static const IconData schedule_outlined = clock;
  static const IconData search_rounded = search;
  static const IconData self_improvement_rounded = wellbeing;
  static const IconData sell_outlined = tag;
  static const IconData show_chart_rounded = chartLine;
  static const IconData sort_rounded = sort;
  static const IconData south_west = arrowDownLeft;
  static const IconData south_west_rounded = arrowDownLeft;
  static const IconData space_dashboard_outlined = dashboard;
  static const IconData speed_rounded = gauge;
  static const IconData storage_outlined = database;
  static const IconData storage_rounded = database;
  static const IconData title_rounded = text;
  static const IconData today = calendar;
  static const IconData today_rounded = calendar;
  static const IconData trending_down_rounded = trendDown;
  static const IconData trending_up_rounded = trendUp;
  static const IconData tune_rounded = preferences;
  static const IconData verified_outlined = verified;
  static const IconData verified_rounded = verified;
  static const IconData warning_amber_rounded = warning;
  static const IconData waves_rounded = wave;
}

class QingheIconChoice {
  const QingheIconChoice({required this.key, required this.label, required this.group, required this.icon});
  final String key;
  final String label;
  final String group;
  final IconData icon;
}

abstract final class QingheIconCatalog {
  static const List<QingheIconChoice> categoryChoices = [
    QingheIconChoice(key: 'category', label: '通用', group: '基础', icon: QingheIcons.category),
    QingheIconChoice(key: 'restaurant', label: '餐饮', group: '生活', icon: QingheIcons.food),
    QingheIconChoice(key: 'coffee', label: '咖啡', group: '生活', icon: QingheIcons.coffee),
    QingheIconChoice(key: 'shopping_bag', label: '购物', group: '生活', icon: QingheIcons.shopping),
    QingheIconChoice(key: 'checkroom', label: '服饰', group: '生活', icon: QingheIcons.clothing),
    QingheIconChoice(key: 'home', label: '住房', group: '生活', icon: QingheIcons.housing),
    QingheIconChoice(key: 'utilities', label: '水电网', group: '生活', icon: QingheIcons.utilities),
    QingheIconChoice(key: 'phone', label: '通讯', group: '生活', icon: QingheIcons.phone),
    QingheIconChoice(key: 'bed', label: '住宿', group: '生活', icon: QingheIcons.bed),
    QingheIconChoice(key: 'directions_bus', label: '公交', group: '出行', icon: QingheIcons.transport),
    QingheIconChoice(key: 'bicycle', label: '骑行', group: '出行', icon: QingheIcons.bicycle),
    QingheIconChoice(key: 'car', label: '驾车', group: '出行', icon: QingheIcons.car),
    QingheIconChoice(key: 'travel', label: '旅行', group: '出行', icon: QingheIcons.travel),
    QingheIconChoice(key: 'school', label: '教育', group: '成长', icon: QingheIcons.education),
    QingheIconChoice(key: 'books', label: '书籍', group: '成长', icon: QingheIcons.books),
    QingheIconChoice(key: 'laptop', label: '数码', group: '成长', icon: QingheIcons.laptop),
    QingheIconChoice(key: 'work', label: '工作', group: '成长', icon: QingheIcons.work),
    QingheIconChoice(key: 'health_and_safety', label: '医疗', group: '健康', icon: QingheIcons.medical),
    QingheIconChoice(key: 'heart', label: '健康', group: '健康', icon: QingheIcons.heart),
    QingheIconChoice(key: 'sports_esports', label: '娱乐', group: '兴趣', icon: QingheIcons.entertainment),
    QingheIconChoice(key: 'music', label: '音乐', group: '兴趣', icon: QingheIcons.music),
    QingheIconChoice(key: 'camera', label: '摄影', group: '兴趣', icon: QingheIcons.camera),
    QingheIconChoice(key: 'beauty', label: '美容', group: '兴趣', icon: QingheIcons.beauty),
    QingheIconChoice(key: 'pet', label: '宠物', group: '兴趣', icon: QingheIcons.pet),
    QingheIconChoice(key: 'family', label: '家庭', group: '关系', icon: QingheIcons.family),
    QingheIconChoice(key: 'gift', label: '礼物', group: '关系', icon: QingheIcons.gift),
    QingheIconChoice(key: 'payments', label: '现金', group: '财务', icon: QingheIcons.payment),
    QingheIconChoice(key: 'bank', label: '银行', group: '财务', icon: QingheIcons.bank),
    QingheIconChoice(key: 'savings', label: '储蓄', group: '财务', icon: QingheIcons.savings),
    QingheIconChoice(key: 'trending_up', label: '投资', group: '财务', icon: QingheIcons.trend),
    QingheIconChoice(key: 'coins', label: '资金', group: '财务', icon: QingheIcons.coins),
    QingheIconChoice(key: 'card_giftcard', label: '奖金', group: '收入', icon: QingheIcons.gift),
    QingheIconChoice(key: 'package', label: '快递', group: '其他', icon: QingheIcons.package),
    QingheIconChoice(key: 'repair', label: '维修', group: '其他', icon: QingheIcons.repair),
    QingheIconChoice(key: 'globe', label: '全球', group: '其他', icon: QingheIcons.globe),
    QingheIconChoice(key: 'more_horiz', label: '其他', group: '其他', icon: QingheIcons.more),
  ];

  static IconData fromStoredName(String name) {
    final normalized = switch (name) {
      'food' => 'restaurant',
      'transport' => 'directions_bus',
      'shopping' => 'shopping_bag',
      'housing' => 'home',
      'education' => 'school',
      'medical' => 'health_and_safety',
      'entertainment' => 'sports_esports',
      'payment' => 'payments',
      'gift' => 'card_giftcard',
      'refund' || 'undo' => 'more_horiz',
      'clothing' => 'checkroom',
      'investment' => 'trending_up',
      'add_circle' => 'category',
      _ => name,
    };
    for (final choice in categoryChoices) {
      if (choice.key == normalized) return choice.icon;
    }
    return QingheIcons.category;
  }
}
