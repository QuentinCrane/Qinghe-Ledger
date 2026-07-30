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

  // BEGIN EXPANDED CATEGORY ICONS
  /// Phosphor `shapes` (regular).
  static const IconData pickerCategory = IconData(0xec5e, fontFamily: regularFamily);
  /// Phosphor `dots-three` (regular).
  static const IconData pickerMoreHoriz = IconData(0xe1fe, fontFamily: regularFamily);
  /// Phosphor `star` (regular).
  static const IconData pickerStar = IconData(0xe46a, fontFamily: regularFamily);
  /// Phosphor `bookmark-simple` (regular).
  static const IconData pickerBookmark = IconData(0xe0ea, fontFamily: regularFamily);
  /// Phosphor `flag` (regular).
  static const IconData pickerFlag = IconData(0xe244, fontFamily: regularFamily);
  /// Phosphor `check-circle` (regular).
  static const IconData pickerCheck = IconData(0xe184, fontFamily: regularFamily);
  /// Phosphor `fork-knife` (regular).
  static const IconData pickerRestaurant = IconData(0xe262, fontFamily: regularFamily);
  /// Phosphor `coffee` (regular).
  static const IconData pickerCoffee = IconData(0xe1c2, fontFamily: regularFamily);
  /// Phosphor `bowl-food` (regular).
  static const IconData pickerBowlFood = IconData(0xeaa4, fontFamily: regularFamily);
  /// Phosphor `bowl-steam` (regular).
  static const IconData pickerBowlSteam = IconData(0xe8e4, fontFamily: regularFamily);
  /// Phosphor `hamburger` (regular).
  static const IconData pickerHamburger = IconData(0xe790, fontFamily: regularFamily);
  /// Phosphor `pizza` (regular).
  static const IconData pickerPizza = IconData(0xe796, fontFamily: regularFamily);
  /// Phosphor `cookie` (regular).
  static const IconData pickerCookie = IconData(0xe6ca, fontFamily: regularFamily);
  /// Phosphor `ice-cream` (regular).
  static const IconData pickerIceCream = IconData(0xe804, fontFamily: regularFamily);
  /// Phosphor `beer-bottle` (regular).
  static const IconData pickerBeer = IconData(0xe7b0, fontFamily: regularFamily);
  /// Phosphor `beer-stein` (regular).
  static const IconData pickerBeerStein = IconData(0xeb62, fontFamily: regularFamily);
  /// Phosphor `wine` (regular).
  static const IconData pickerWine = IconData(0xe6b2, fontFamily: regularFamily);
  /// Phosphor `carrot` (regular).
  static const IconData pickerCarrot = IconData(0xed38, fontFamily: regularFamily);
  /// Phosphor `fish` (regular).
  static const IconData pickerFish = IconData(0xe728, fontFamily: regularFamily);
  /// Phosphor `egg` (regular).
  static const IconData pickerEgg = IconData(0xe812, fontFamily: regularFamily);
  /// Phosphor `bread` (regular).
  static const IconData pickerBread = IconData(0xe81c, fontFamily: regularFamily);
  /// Phosphor `avocado` (regular).
  static const IconData pickerAvocado = IconData(0xee04, fontFamily: regularFamily);
  /// Phosphor `bus` (regular).
  static const IconData pickerDirectionsBus = IconData(0xe106, fontFamily: regularFamily);
  /// Phosphor `bicycle` (regular).
  static const IconData pickerBicycle = IconData(0xe0d6, fontFamily: regularFamily);
  /// Phosphor `car` (regular).
  static const IconData pickerCar = IconData(0xe112, fontFamily: regularFamily);
  /// Phosphor `car-profile` (regular).
  static const IconData pickerCarProfile = IconData(0xe8cc, fontFamily: regularFamily);
  /// Phosphor `taxi` (regular).
  static const IconData pickerTaxi = IconData(0xe902, fontFamily: regularFamily);
  /// Phosphor `motorcycle` (regular).
  static const IconData pickerMotorcycle = IconData(0xe80a, fontFamily: regularFamily);
  /// Phosphor `scooter` (regular).
  static const IconData pickerScooter = IconData(0xe820, fontFamily: regularFamily);
  /// Phosphor `train` (regular).
  static const IconData pickerTrain = IconData(0xe496, fontFamily: regularFamily);
  /// Phosphor `train-regional` (regular).
  static const IconData pickerTrainRegional = IconData(0xe49e, fontFamily: regularFamily);
  /// Phosphor `train-simple` (regular).
  static const IconData pickerSubway = IconData(0xe4a0, fontFamily: regularFamily);
  /// Phosphor `airplane` (regular).
  static const IconData pickerAirplane = IconData(0xe002, fontFamily: regularFamily);
  /// Phosphor `airplane-takeoff` (regular).
  static const IconData pickerAirplaneTakeoff = IconData(0xe504, fontFamily: regularFamily);
  /// Phosphor `airplane-landing` (regular).
  static const IconData pickerAirplaneLanding = IconData(0xe502, fontFamily: regularFamily);
  /// Phosphor `airplane-tilt` (regular).
  static const IconData pickerTravel = IconData(0xe5d6, fontFamily: regularFamily);
  /// Phosphor `boat` (regular).
  static const IconData pickerBoat = IconData(0xe786, fontFamily: regularFamily);
  /// Phosphor `sailboat` (regular).
  static const IconData pickerSailboat = IconData(0xe78a, fontFamily: regularFamily);
  /// Phosphor `gas-pump` (regular).
  static const IconData pickerGasPump = IconData(0xe768, fontFamily: regularFamily);
  /// Phosphor `charging-station` (regular).
  static const IconData pickerChargingStation = IconData(0xe8d0, fontFamily: regularFamily);
  /// Phosphor `map-pin` (regular).
  static const IconData pickerMapPin = IconData(0xe316, fontFamily: regularFamily);
  /// Phosphor `navigation-arrow` (regular).
  static const IconData pickerNavigation = IconData(0xeade, fontFamily: regularFamily);
  /// Phosphor `shopping-bag` (regular).
  static const IconData pickerShoppingBag = IconData(0xe416, fontFamily: regularFamily);
  /// Phosphor `shopping-cart` (regular).
  static const IconData pickerShoppingCart = IconData(0xe41e, fontFamily: regularFamily);
  /// Phosphor `basket` (regular).
  static const IconData pickerBasket = IconData(0xe964, fontFamily: regularFamily);
  /// Phosphor `storefront` (regular).
  static const IconData pickerStorefront = IconData(0xe470, fontFamily: regularFamily);
  /// Phosphor `package` (regular).
  static const IconData pickerPackage = IconData(0xe390, fontFamily: regularFamily);
  /// Phosphor `t-shirt` (regular).
  static const IconData pickerCheckroom = IconData(0xe670, fontFamily: regularFamily);
  /// Phosphor `shirt-folded` (regular).
  static const IconData pickerShirt = IconData(0xea92, fontFamily: regularFamily);
  /// Phosphor `pants` (regular).
  static const IconData pickerPants = IconData(0xec88, fontFamily: regularFamily);
  /// Phosphor `sneaker` (regular).
  static const IconData pickerSneaker = IconData(0xe80c, fontFamily: regularFamily);
  /// Phosphor `watch` (regular).
  static const IconData pickerWatch = IconData(0xe4e6, fontFamily: regularFamily);
  /// Phosphor `handbag` (regular).
  static const IconData pickerHandbag = IconData(0xe29c, fontFamily: regularFamily);
  /// Phosphor `sunglasses` (regular).
  static const IconData pickerSunglasses = IconData(0xe816, fontFamily: regularFamily);
  /// Phosphor `device-mobile` (regular).
  static const IconData pickerDeviceMobile = IconData(0xe1e0, fontFamily: regularFamily);
  /// Phosphor `laptop` (regular).
  static const IconData pickerLaptop = IconData(0xe586, fontFamily: regularFamily);
  /// Phosphor `devices` (regular).
  static const IconData pickerDevices = IconData(0xeba4, fontFamily: regularFamily);
  /// Phosphor `house` (regular).
  static const IconData pickerHome = IconData(0xe2c2, fontFamily: regularFamily);
  /// Phosphor `house-line` (regular).
  static const IconData pickerHouseLine = IconData(0xe2c4, fontFamily: regularFamily);
  /// Phosphor `building-apartment` (regular).
  static const IconData pickerBuildingApartment = IconData(0xe0fe, fontFamily: regularFamily);
  /// Phosphor `building-office` (regular).
  static const IconData pickerBuildingOffice = IconData(0xe0ff, fontFamily: regularFamily);
  /// Phosphor `buildings` (regular).
  static const IconData pickerBuildings = IconData(0xe102, fontFamily: regularFamily);
  /// Phosphor `warehouse` (regular).
  static const IconData pickerWarehouse = IconData(0xecd4, fontFamily: regularFamily);
  /// Phosphor `bed` (regular).
  static const IconData pickerBed = IconData(0xe0cc, fontFamily: regularFamily);
  /// Phosphor `chair` (regular).
  static const IconData pickerChair = IconData(0xe950, fontFamily: regularFamily);
  /// Phosphor `couch` (regular).
  static const IconData pickerCouch = IconData(0xe7f6, fontFamily: regularFamily);
  /// Phosphor `bathtub` (regular).
  static const IconData pickerBathtub = IconData(0xe81e, fontFamily: regularFamily);
  /// Phosphor `shower` (regular).
  static const IconData pickerShower = IconData(0xe776, fontFamily: regularFamily);
  /// Phosphor `lamp` (regular).
  static const IconData pickerLamp = IconData(0xe638, fontFamily: regularFamily);
  /// Phosphor `lightbulb` (regular).
  static const IconData pickerLightbulb = IconData(0xe2dc, fontFamily: regularFamily);
  /// Phosphor `plug` (regular).
  static const IconData pickerPlug = IconData(0xe946, fontFamily: regularFamily);
  /// Phosphor `wifi-high` (regular).
  static const IconData pickerWifi = IconData(0xe4ea, fontFamily: regularFamily);
  /// Phosphor `fan` (regular).
  static const IconData pickerFan = IconData(0xe9f2, fontFamily: regularFamily);
  /// Phosphor `fire` (regular).
  static const IconData pickerFire = IconData(0xe242, fontFamily: regularFamily);
  /// Phosphor `broom` (regular).
  static const IconData pickerBroom = IconData(0xec54, fontFamily: regularFamily);
  /// Phosphor `graduation-cap` (regular).
  static const IconData pickerSchool = IconData(0xe62c, fontFamily: regularFamily);
  /// Phosphor `student` (regular).
  static const IconData pickerStudent = IconData(0xe73e, fontFamily: regularFamily);
  /// Phosphor `books` (regular).
  static const IconData pickerBooks = IconData(0xe758, fontFamily: regularFamily);
  /// Phosphor `book-open` (regular).
  static const IconData pickerBookOpen = IconData(0xe0e6, fontFamily: regularFamily);
  /// Phosphor `notebook` (regular).
  static const IconData pickerNotebook = IconData(0xe34e, fontFamily: regularFamily);
  /// Phosphor `pencil-ruler` (regular).
  static const IconData pickerPencilRuler = IconData(0xe906, fontFamily: regularFamily);
  /// Phosphor `certificate` (regular).
  static const IconData pickerCertificate = IconData(0xe766, fontFamily: regularFamily);
  /// Phosphor `desktop` (regular).
  static const IconData pickerDesktop = IconData(0xe560, fontFamily: regularFamily);
  /// Phosphor `printer` (regular).
  static const IconData pickerPrinter = IconData(0xe3dc, fontFamily: regularFamily);
  /// Phosphor `code` (regular).
  static const IconData pickerCode = IconData(0xe1bc, fontFamily: regularFamily);
  /// Phosphor `presentation-chart` (regular).
  static const IconData pickerPresentation = IconData(0xe656, fontFamily: regularFamily);
  /// Phosphor `briefcase` (regular).
  static const IconData pickerWork = IconData(0xe0ee, fontFamily: regularFamily);
  /// Phosphor `briefcase-metal` (regular).
  static const IconData pickerBriefcaseMetal = IconData(0xe5f2, fontFamily: regularFamily);
  /// Phosphor `factory` (regular).
  static const IconData pickerFactory = IconData(0xe760, fontFamily: regularFamily);
  /// Phosphor `wrench` (regular).
  static const IconData pickerTools = IconData(0xe5d4, fontFamily: regularFamily);
  /// Phosphor `hammer` (regular).
  static const IconData pickerHammer = IconData(0xe80e, fontFamily: regularFamily);
  /// Phosphor `paint-brush` (regular).
  static const IconData pickerPaintBrush = IconData(0xe6f0, fontFamily: regularFamily);
  /// Phosphor `scissors` (regular).
  static const IconData pickerScissors = IconData(0xeae0, fontFamily: regularFamily);
  /// Phosphor `truck` (regular).
  static const IconData pickerTruck = IconData(0xe4b4, fontFamily: regularFamily);
  /// Phosphor `first-aid` (regular).
  static const IconData pickerHealthAndSafety = IconData(0xe56e, fontFamily: regularFamily);
  /// Phosphor `hospital` (regular).
  static const IconData pickerHospital = IconData(0xe844, fontFamily: regularFamily);
  /// Phosphor `pill` (regular).
  static const IconData pickerPill = IconData(0xe700, fontFamily: regularFamily);
  /// Phosphor `tooth` (regular).
  static const IconData pickerTooth = IconData(0xe9cc, fontFamily: regularFamily);
  /// Phosphor `syringe` (regular).
  static const IconData pickerSyringe = IconData(0xe968, fontFamily: regularFamily);
  /// Phosphor `stethoscope` (regular).
  static const IconData pickerStethoscope = IconData(0xe7ea, fontFamily: regularFamily);
  /// Phosphor `heart` (regular).
  static const IconData pickerHeart = IconData(0xe2a8, fontFamily: regularFamily);
  /// Phosphor `heartbeat` (regular).
  static const IconData pickerHeartbeat = IconData(0xe2ac, fontFamily: regularFamily);
  /// Phosphor `barbell` (regular).
  static const IconData pickerBarbell = IconData(0xe0b6, fontFamily: regularFamily);
  /// Phosphor `person-simple-run` (regular).
  static const IconData pickerRunning = IconData(0xe730, fontFamily: regularFamily);
  /// Phosphor `swimming-pool` (regular).
  static const IconData pickerSwimming = IconData(0xecb6, fontFamily: regularFamily);
  /// Phosphor `basketball` (regular).
  static const IconData pickerBasketball = IconData(0xe724, fontFamily: regularFamily);
  /// Phosphor `soccer-ball` (regular).
  static const IconData pickerSoccer = IconData(0xe716, fontFamily: regularFamily);
  /// Phosphor `person-simple-tai-chi` (regular).
  static const IconData pickerWellbeing = IconData(0xed5c, fontFamily: regularFamily);
  /// Phosphor `game-controller` (regular).
  static const IconData pickerSportsEsports = IconData(0xe26e, fontFamily: regularFamily);
  /// Phosphor `music-notes` (regular).
  static const IconData pickerMusic = IconData(0xe340, fontFamily: regularFamily);
  /// Phosphor `headphones` (regular).
  static const IconData pickerHeadphones = IconData(0xe2a6, fontFamily: regularFamily);
  /// Phosphor `film-reel` (regular).
  static const IconData pickerFilm = IconData(0xe8c0, fontFamily: regularFamily);
  /// Phosphor `television` (regular).
  static const IconData pickerTelevision = IconData(0xe754, fontFamily: regularFamily);
  /// Phosphor `ticket` (regular).
  static const IconData pickerTicket = IconData(0xe490, fontFamily: regularFamily);
  /// Phosphor `microphone` (regular).
  static const IconData pickerMicrophone = IconData(0xe326, fontFamily: regularFamily);
  /// Phosphor `dice-five` (regular).
  static const IconData pickerDice = IconData(0xe1ee, fontFamily: regularFamily);
  /// Phosphor `bowling-ball` (regular).
  static const IconData pickerBowling = IconData(0xea34, fontFamily: regularFamily);
  /// Phosphor `camera` (regular).
  static const IconData pickerCamera = IconData(0xe10e, fontFamily: regularFamily);
  /// Phosphor `confetti` (regular).
  static const IconData pickerConfetti = IconData(0xe81a, fontFamily: regularFamily);
  /// Phosphor `cake` (regular).
  static const IconData pickerCake = IconData(0xe780, fontFamily: regularFamily);
  /// Phosphor `flower` (regular).
  static const IconData pickerBeauty = IconData(0xe75e, fontFamily: regularFamily);
  /// Phosphor `users-three` (regular).
  static const IconData pickerFamily = IconData(0xe68e, fontFamily: regularFamily);
  /// Phosphor `users` (regular).
  static const IconData pickerUsers = IconData(0xe4d6, fontFamily: regularFamily);
  /// Phosphor `users-four` (regular).
  static const IconData pickerUsersFour = IconData(0xe68c, fontFamily: regularFamily);
  /// Phosphor `person` (regular).
  static const IconData pickerPerson = IconData(0xe3a8, fontFamily: regularFamily);
  /// Phosphor `baby` (regular).
  static const IconData pickerBaby = IconData(0xe774, fontFamily: regularFamily);
  /// Phosphor `baby-carriage` (regular).
  static const IconData pickerBabyCarriage = IconData(0xe818, fontFamily: regularFamily);
  /// Phosphor `paw-print` (regular).
  static const IconData pickerPet = IconData(0xe648, fontFamily: regularFamily);
  /// Phosphor `dog` (regular).
  static const IconData pickerDog = IconData(0xe74a, fontFamily: regularFamily);
  /// Phosphor `cat` (regular).
  static const IconData pickerCat = IconData(0xe748, fontFamily: regularFamily);
  /// Phosphor `hand-heart` (regular).
  static const IconData pickerHandHeart = IconData(0xe810, fontFamily: regularFamily);
  /// Phosphor `gift` (regular).
  static const IconData pickerGift = IconData(0xe276, fontFamily: regularFamily);
  /// Phosphor `flower-lotus` (regular).
  static const IconData pickerFlowerLotus = IconData(0xe6cc, fontFamily: regularFamily);
  /// Phosphor `flower-tulip` (regular).
  static const IconData pickerFlowerTulip = IconData(0xeacc, fontFamily: regularFamily);
  /// Phosphor `money` (regular).
  static const IconData pickerPayments = IconData(0xe588, fontFamily: regularFamily);
  /// Phosphor `money-wavy` (regular).
  static const IconData pickerMoneyWavy = IconData(0xee68, fontFamily: regularFamily);
  /// Phosphor `bank` (regular).
  static const IconData pickerBank = IconData(0xe0b4, fontFamily: regularFamily);
  /// Phosphor `credit-card` (regular).
  static const IconData pickerCreditCard = IconData(0xe1d2, fontFamily: regularFamily);
  /// Phosphor `receipt` (regular).
  static const IconData pickerReceipt = IconData(0xe3ec, fontFamily: regularFamily);
  /// Phosphor `piggy-bank` (regular).
  static const IconData pickerSavings = IconData(0xea04, fontFamily: regularFamily);
  /// Phosphor `coins` (regular).
  static const IconData pickerCoins = IconData(0xe78e, fontFamily: regularFamily);
  /// Phosphor `coin` (regular).
  static const IconData pickerCoin = IconData(0xe60e, fontFamily: regularFamily);
  /// Phosphor `hand-coins` (regular).
  static const IconData pickerHandCoins = IconData(0xea8c, fontFamily: regularFamily);
  /// Phosphor `currency-cny` (regular).
  static const IconData pickerCurrencyCny = IconData(0xe54e, fontFamily: regularFamily);
  /// Phosphor `trend-up` (regular).
  static const IconData pickerTrendingUp = IconData(0xe4ae, fontFamily: regularFamily);
  /// Phosphor `chart-line-up` (regular).
  static const IconData pickerChartLineUp = IconData(0xe156, fontFamily: regularFamily);
  /// Phosphor `calculator` (regular).
  static const IconData pickerCalculator = IconData(0xe538, fontFamily: regularFamily);
  /// Phosphor `arrows-left-right` (regular).
  static const IconData pickerTransfer = IconData(0xe0a0, fontFamily: regularFamily);
  /// Phosphor `arrow-counter-clockwise` (regular).
  static const IconData pickerRefund = IconData(0xe038, fontFamily: regularFamily);
  /// Phosphor `lightning` (regular).
  static const IconData pickerUtilities = IconData(0xe2de, fontFamily: regularFamily);
  /// Phosphor `device-mobile` (regular).
  static const IconData pickerPhone = IconData(0xe1e0, fontFamily: regularFamily);
  /// Phosphor `wrench` (regular).
  static const IconData pickerRepair = IconData(0xe5d4, fontFamily: regularFamily);
  /// Phosphor `t-shirt` (regular).
  static const IconData pickerLaundry = IconData(0xe670, fontFamily: regularFamily);
  /// Phosphor `truck` (regular).
  static const IconData pickerDelivery = IconData(0xe4b4, fontFamily: regularFamily);
  /// Phosphor `shield-check` (regular).
  static const IconData pickerSecurity = IconData(0xe40c, fontFamily: regularFamily);
  /// Phosphor `umbrella` (regular).
  static const IconData pickerUmbrella = IconData(0xe684, fontFamily: regularFamily);
  /// Phosphor `sun` (regular).
  static const IconData pickerSun = IconData(0xe472, fontFamily: regularFamily);
  /// Phosphor `moon-stars` (regular).
  static const IconData pickerMoon = IconData(0xe58e, fontFamily: regularFamily);
  /// Phosphor `tree` (regular).
  static const IconData pickerTree = IconData(0xe6da, fontFamily: regularFamily);
  /// Phosphor `plant` (regular).
  static const IconData pickerPlant = IconData(0xebae, fontFamily: regularFamily);
  /// Phosphor `potted-plant` (regular).
  static const IconData pickerPottedPlant = IconData(0xec22, fontFamily: regularFamily);
  /// Phosphor `globe-hemisphere-east` (regular).
  static const IconData pickerGlobe = IconData(0xe28a, fontFamily: regularFamily);
  /// Phosphor `briefcase` (regular).
  static const IconData pickerSalary = IconData(0xe0ee, fontFamily: regularFamily);
  /// Phosphor `gift` (regular).
  static const IconData pickerBonus = IconData(0xe276, fontFamily: regularFamily);
  /// Phosphor `clock` (regular).
  static const IconData pickerPartTime = IconData(0xe19a, fontFamily: regularFamily);
  /// Phosphor `chart-line-up` (regular).
  static const IconData pickerInvestment = IconData(0xe156, fontFamily: regularFamily);
  /// Phosphor `envelope` (regular).
  static const IconData pickerRedPacket = IconData(0xe214, fontFamily: regularFamily);
  /// Phosphor `medal` (regular).
  static const IconData pickerAward = IconData(0xe320, fontFamily: regularFamily);
  /// Phosphor `storefront` (regular).
  static const IconData pickerSell = IconData(0xe470, fontFamily: regularFamily);
  /// Phosphor `plus-circle` (regular).
  static const IconData pickerOtherIncome = IconData(0xe3d6, fontFamily: regularFamily);
  // END EXPANDED CATEGORY ICONS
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
  /// Phosphor `list` (regular).
  static const IconData list = IconData(0xe2f0, fontFamily: regularFamily);
  /// Phosphor `caret-down` (regular).
  static const IconData chevron_down = IconData(0xe136, fontFamily: regularFamily);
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
    QingheIconChoice(key: 'category', label: '通用分类', group: '基础', icon: QingheIcons.pickerCategory),
    QingheIconChoice(key: 'more_horiz', label: '其他', group: '基础', icon: QingheIcons.pickerMoreHoriz),
    QingheIconChoice(key: 'star', label: '收藏', group: '基础', icon: QingheIcons.pickerStar),
    QingheIconChoice(key: 'bookmark', label: '收藏夹', group: '基础', icon: QingheIcons.pickerBookmark),
    QingheIconChoice(key: 'flag', label: '标记', group: '基础', icon: QingheIcons.pickerFlag),
    QingheIconChoice(key: 'check', label: '已完成', group: '基础', icon: QingheIcons.pickerCheck),
    QingheIconChoice(key: 'restaurant', label: '正餐', group: '餐饮', icon: QingheIcons.pickerRestaurant),
    QingheIconChoice(key: 'coffee', label: '咖啡', group: '餐饮', icon: QingheIcons.pickerCoffee),
    QingheIconChoice(key: 'bowl_food', label: '餐食', group: '餐饮', icon: QingheIcons.pickerBowlFood),
    QingheIconChoice(key: 'bowl_steam', label: '热食', group: '餐饮', icon: QingheIcons.pickerBowlSteam),
    QingheIconChoice(key: 'hamburger', label: '汉堡快餐', group: '餐饮', icon: QingheIcons.pickerHamburger),
    QingheIconChoice(key: 'pizza', label: '披萨', group: '餐饮', icon: QingheIcons.pickerPizza),
    QingheIconChoice(key: 'cookie', label: '零食', group: '餐饮', icon: QingheIcons.pickerCookie),
    QingheIconChoice(key: 'ice_cream', label: '甜品', group: '餐饮', icon: QingheIcons.pickerIceCream),
    QingheIconChoice(key: 'beer', label: '啤酒', group: '餐饮', icon: QingheIcons.pickerBeer),
    QingheIconChoice(key: 'beer_stein', label: '酒馆', group: '餐饮', icon: QingheIcons.pickerBeerStein),
    QingheIconChoice(key: 'wine', label: '红酒', group: '餐饮', icon: QingheIcons.pickerWine),
    QingheIconChoice(key: 'carrot', label: '蔬菜', group: '餐饮', icon: QingheIcons.pickerCarrot),
    QingheIconChoice(key: 'fish', label: '水产', group: '餐饮', icon: QingheIcons.pickerFish),
    QingheIconChoice(key: 'egg', label: '早餐', group: '餐饮', icon: QingheIcons.pickerEgg),
    QingheIconChoice(key: 'bread', label: '面包', group: '餐饮', icon: QingheIcons.pickerBread),
    QingheIconChoice(key: 'avocado', label: '轻食', group: '餐饮', icon: QingheIcons.pickerAvocado),
    QingheIconChoice(key: 'directions_bus', label: '公交', group: '出行', icon: QingheIcons.pickerDirectionsBus),
    QingheIconChoice(key: 'bicycle', label: '骑行', group: '出行', icon: QingheIcons.pickerBicycle),
    QingheIconChoice(key: 'car', label: '驾车', group: '出行', icon: QingheIcons.pickerCar),
    QingheIconChoice(key: 'car_profile', label: '汽车', group: '出行', icon: QingheIcons.pickerCarProfile),
    QingheIconChoice(key: 'taxi', label: '出租车', group: '出行', icon: QingheIcons.pickerTaxi),
    QingheIconChoice(key: 'motorcycle', label: '摩托车', group: '出行', icon: QingheIcons.pickerMotorcycle),
    QingheIconChoice(key: 'scooter', label: '电动车', group: '出行', icon: QingheIcons.pickerScooter),
    QingheIconChoice(key: 'train', label: '火车', group: '出行', icon: QingheIcons.pickerTrain),
    QingheIconChoice(key: 'train_regional', label: '高铁', group: '出行', icon: QingheIcons.pickerTrainRegional),
    QingheIconChoice(key: 'subway', label: '地铁', group: '出行', icon: QingheIcons.pickerSubway),
    QingheIconChoice(key: 'airplane', label: '飞机', group: '出行', icon: QingheIcons.pickerAirplane),
    QingheIconChoice(key: 'airplane_takeoff', label: '出发航班', group: '出行', icon: QingheIcons.pickerAirplaneTakeoff),
    QingheIconChoice(key: 'airplane_landing', label: '到达航班', group: '出行', icon: QingheIcons.pickerAirplaneLanding),
    QingheIconChoice(key: 'travel', label: '旅行', group: '出行', icon: QingheIcons.pickerTravel),
    QingheIconChoice(key: 'boat', label: '船舶', group: '出行', icon: QingheIcons.pickerBoat),
    QingheIconChoice(key: 'sailboat', label: '帆船', group: '出行', icon: QingheIcons.pickerSailboat),
    QingheIconChoice(key: 'gas_pump', label: '加油', group: '出行', icon: QingheIcons.pickerGasPump),
    QingheIconChoice(key: 'charging_station', label: '充电', group: '出行', icon: QingheIcons.pickerChargingStation),
    QingheIconChoice(key: 'map_pin', label: '地点', group: '出行', icon: QingheIcons.pickerMapPin),
    QingheIconChoice(key: 'navigation', label: '导航', group: '出行', icon: QingheIcons.pickerNavigation),
    QingheIconChoice(key: 'shopping_bag', label: '购物', group: '购物', icon: QingheIcons.pickerShoppingBag),
    QingheIconChoice(key: 'shopping_cart', label: '购物车', group: '购物', icon: QingheIcons.pickerShoppingCart),
    QingheIconChoice(key: 'basket', label: '商超', group: '购物', icon: QingheIcons.pickerBasket),
    QingheIconChoice(key: 'storefront', label: '门店', group: '购物', icon: QingheIcons.pickerStorefront),
    QingheIconChoice(key: 'package', label: '快递', group: '购物', icon: QingheIcons.pickerPackage),
    QingheIconChoice(key: 'checkroom', label: '服饰', group: '购物', icon: QingheIcons.pickerCheckroom),
    QingheIconChoice(key: 'shirt', label: '衬衫', group: '购物', icon: QingheIcons.pickerShirt),
    QingheIconChoice(key: 'pants', label: '裤装', group: '购物', icon: QingheIcons.pickerPants),
    QingheIconChoice(key: 'sneaker', label: '鞋履', group: '购物', icon: QingheIcons.pickerSneaker),
    QingheIconChoice(key: 'watch', label: '手表', group: '购物', icon: QingheIcons.pickerWatch),
    QingheIconChoice(key: 'handbag', label: '箱包', group: '购物', icon: QingheIcons.pickerHandbag),
    QingheIconChoice(key: 'sunglasses', label: '眼镜', group: '购物', icon: QingheIcons.pickerSunglasses),
    QingheIconChoice(key: 'device_mobile', label: '手机', group: '购物', icon: QingheIcons.pickerDeviceMobile),
    QingheIconChoice(key: 'laptop', label: '电脑', group: '购物', icon: QingheIcons.pickerLaptop),
    QingheIconChoice(key: 'devices', label: '数码设备', group: '购物', icon: QingheIcons.pickerDevices),
    QingheIconChoice(key: 'home', label: '住房', group: '居住', icon: QingheIcons.pickerHome),
    QingheIconChoice(key: 'house_line', label: '房屋', group: '居住', icon: QingheIcons.pickerHouseLine),
    QingheIconChoice(key: 'building_apartment', label: '公寓', group: '居住', icon: QingheIcons.pickerBuildingApartment),
    QingheIconChoice(key: 'building_office', label: '写字楼', group: '居住', icon: QingheIcons.pickerBuildingOffice),
    QingheIconChoice(key: 'buildings', label: '楼宇', group: '居住', icon: QingheIcons.pickerBuildings),
    QingheIconChoice(key: 'warehouse', label: '仓储', group: '居住', icon: QingheIcons.pickerWarehouse),
    QingheIconChoice(key: 'bed', label: '住宿', group: '居住', icon: QingheIcons.pickerBed),
    QingheIconChoice(key: 'chair', label: '家具', group: '居住', icon: QingheIcons.pickerChair),
    QingheIconChoice(key: 'couch', label: '沙发', group: '居住', icon: QingheIcons.pickerCouch),
    QingheIconChoice(key: 'bathtub', label: '卫浴', group: '居住', icon: QingheIcons.pickerBathtub),
    QingheIconChoice(key: 'shower', label: '淋浴', group: '居住', icon: QingheIcons.pickerShower),
    QingheIconChoice(key: 'lamp', label: '灯具', group: '居住', icon: QingheIcons.pickerLamp),
    QingheIconChoice(key: 'lightbulb', label: '照明', group: '居住', icon: QingheIcons.pickerLightbulb),
    QingheIconChoice(key: 'plug', label: '电费', group: '居住', icon: QingheIcons.pickerPlug),
    QingheIconChoice(key: 'wifi', label: '宽带', group: '居住', icon: QingheIcons.pickerWifi),
    QingheIconChoice(key: 'fan', label: '家电', group: '居住', icon: QingheIcons.pickerFan),
    QingheIconChoice(key: 'fire', label: '燃气', group: '居住', icon: QingheIcons.pickerFire),
    QingheIconChoice(key: 'broom', label: '清洁', group: '居住', icon: QingheIcons.pickerBroom),
    QingheIconChoice(key: 'school', label: '教育', group: '学习', icon: QingheIcons.pickerSchool),
    QingheIconChoice(key: 'student', label: '学生', group: '学习', icon: QingheIcons.pickerStudent),
    QingheIconChoice(key: 'books', label: '书籍', group: '学习', icon: QingheIcons.pickerBooks),
    QingheIconChoice(key: 'book_open', label: '阅读', group: '学习', icon: QingheIcons.pickerBookOpen),
    QingheIconChoice(key: 'notebook', label: '笔记', group: '学习', icon: QingheIcons.pickerNotebook),
    QingheIconChoice(key: 'pencil_ruler', label: '文具', group: '学习', icon: QingheIcons.pickerPencilRuler),
    QingheIconChoice(key: 'certificate', label: '证书', group: '学习', icon: QingheIcons.pickerCertificate),
    QingheIconChoice(key: 'desktop', label: '台式机', group: '学习', icon: QingheIcons.pickerDesktop),
    QingheIconChoice(key: 'printer', label: '打印', group: '学习', icon: QingheIcons.pickerPrinter),
    QingheIconChoice(key: 'code', label: '编程', group: '学习', icon: QingheIcons.pickerCode),
    QingheIconChoice(key: 'presentation', label: '演示', group: '学习', icon: QingheIcons.pickerPresentation),
    QingheIconChoice(key: 'work', label: '工作', group: '工作', icon: QingheIcons.pickerWork),
    QingheIconChoice(key: 'briefcase_metal', label: '办公', group: '工作', icon: QingheIcons.pickerBriefcaseMetal),
    QingheIconChoice(key: 'factory', label: '工厂', group: '工作', icon: QingheIcons.pickerFactory),
    QingheIconChoice(key: 'tools', label: '工具', group: '工作', icon: QingheIcons.pickerTools),
    QingheIconChoice(key: 'hammer', label: '工程', group: '工作', icon: QingheIcons.pickerHammer),
    QingheIconChoice(key: 'paint_brush', label: '设计', group: '工作', icon: QingheIcons.pickerPaintBrush),
    QingheIconChoice(key: 'scissors', label: '手工', group: '工作', icon: QingheIcons.pickerScissors),
    QingheIconChoice(key: 'truck', label: '运输', group: '工作', icon: QingheIcons.pickerTruck),
    QingheIconChoice(key: 'health_and_safety', label: '医疗', group: '健康', icon: QingheIcons.pickerHealthAndSafety),
    QingheIconChoice(key: 'hospital', label: '医院', group: '健康', icon: QingheIcons.pickerHospital),
    QingheIconChoice(key: 'pill', label: '药品', group: '健康', icon: QingheIcons.pickerPill),
    QingheIconChoice(key: 'tooth', label: '牙科', group: '健康', icon: QingheIcons.pickerTooth),
    QingheIconChoice(key: 'syringe', label: '注射', group: '健康', icon: QingheIcons.pickerSyringe),
    QingheIconChoice(key: 'stethoscope', label: '诊疗', group: '健康', icon: QingheIcons.pickerStethoscope),
    QingheIconChoice(key: 'heart', label: '健康', group: '健康', icon: QingheIcons.pickerHeart),
    QingheIconChoice(key: 'heartbeat', label: '心率', group: '健康', icon: QingheIcons.pickerHeartbeat),
    QingheIconChoice(key: 'barbell', label: '健身', group: '健康', icon: QingheIcons.pickerBarbell),
    QingheIconChoice(key: 'running', label: '跑步', group: '健康', icon: QingheIcons.pickerRunning),
    QingheIconChoice(key: 'swimming', label: '游泳', group: '健康', icon: QingheIcons.pickerSwimming),
    QingheIconChoice(key: 'basketball', label: '篮球', group: '健康', icon: QingheIcons.pickerBasketball),
    QingheIconChoice(key: 'soccer', label: '足球', group: '健康', icon: QingheIcons.pickerSoccer),
    QingheIconChoice(key: 'wellbeing', label: '冥想', group: '健康', icon: QingheIcons.pickerWellbeing),
    QingheIconChoice(key: 'sports_esports', label: '游戏', group: '娱乐', icon: QingheIcons.pickerSportsEsports),
    QingheIconChoice(key: 'music', label: '音乐', group: '娱乐', icon: QingheIcons.pickerMusic),
    QingheIconChoice(key: 'headphones', label: '耳机', group: '娱乐', icon: QingheIcons.pickerHeadphones),
    QingheIconChoice(key: 'film', label: '电影', group: '娱乐', icon: QingheIcons.pickerFilm),
    QingheIconChoice(key: 'television', label: '电视', group: '娱乐', icon: QingheIcons.pickerTelevision),
    QingheIconChoice(key: 'ticket', label: '票务', group: '娱乐', icon: QingheIcons.pickerTicket),
    QingheIconChoice(key: 'microphone', label: '演出', group: '娱乐', icon: QingheIcons.pickerMicrophone),
    QingheIconChoice(key: 'dice', label: '桌游', group: '娱乐', icon: QingheIcons.pickerDice),
    QingheIconChoice(key: 'bowling', label: '保龄球', group: '娱乐', icon: QingheIcons.pickerBowling),
    QingheIconChoice(key: 'camera', label: '摄影', group: '娱乐', icon: QingheIcons.pickerCamera),
    QingheIconChoice(key: 'confetti', label: '聚会', group: '娱乐', icon: QingheIcons.pickerConfetti),
    QingheIconChoice(key: 'cake', label: '庆祝', group: '娱乐', icon: QingheIcons.pickerCake),
    QingheIconChoice(key: 'beauty', label: '美容', group: '娱乐', icon: QingheIcons.pickerBeauty),
    QingheIconChoice(key: 'family', label: '家庭', group: '关系', icon: QingheIcons.pickerFamily),
    QingheIconChoice(key: 'users', label: '群体', group: '关系', icon: QingheIcons.pickerUsers),
    QingheIconChoice(key: 'users_four', label: '多人', group: '关系', icon: QingheIcons.pickerUsersFour),
    QingheIconChoice(key: 'person', label: '个人', group: '关系', icon: QingheIcons.pickerPerson),
    QingheIconChoice(key: 'baby', label: '育儿', group: '关系', icon: QingheIcons.pickerBaby),
    QingheIconChoice(key: 'baby_carriage', label: '母婴', group: '关系', icon: QingheIcons.pickerBabyCarriage),
    QingheIconChoice(key: 'pet', label: '宠物', group: '关系', icon: QingheIcons.pickerPet),
    QingheIconChoice(key: 'dog', label: '狗狗', group: '关系', icon: QingheIcons.pickerDog),
    QingheIconChoice(key: 'cat', label: '猫咪', group: '关系', icon: QingheIcons.pickerCat),
    QingheIconChoice(key: 'hand_heart', label: '关爱', group: '关系', icon: QingheIcons.pickerHandHeart),
    QingheIconChoice(key: 'gift', label: '礼物', group: '关系', icon: QingheIcons.pickerGift),
    QingheIconChoice(key: 'flower_lotus', label: '心意', group: '关系', icon: QingheIcons.pickerFlowerLotus),
    QingheIconChoice(key: 'flower_tulip', label: '鲜花', group: '关系', icon: QingheIcons.pickerFlowerTulip),
    QingheIconChoice(key: 'payments', label: '现金', group: '财务', icon: QingheIcons.pickerPayments),
    QingheIconChoice(key: 'money_wavy', label: '现金流', group: '财务', icon: QingheIcons.pickerMoneyWavy),
    QingheIconChoice(key: 'bank', label: '银行', group: '财务', icon: QingheIcons.pickerBank),
    QingheIconChoice(key: 'credit_card', label: '银行卡', group: '财务', icon: QingheIcons.pickerCreditCard),
    QingheIconChoice(key: 'receipt', label: '票据', group: '财务', icon: QingheIcons.pickerReceipt),
    QingheIconChoice(key: 'savings', label: '储蓄', group: '财务', icon: QingheIcons.pickerSavings),
    QingheIconChoice(key: 'coins', label: '硬币', group: '财务', icon: QingheIcons.pickerCoins),
    QingheIconChoice(key: 'coin', label: '零钱', group: '财务', icon: QingheIcons.pickerCoin),
    QingheIconChoice(key: 'hand_coins', label: '收款', group: '财务', icon: QingheIcons.pickerHandCoins),
    QingheIconChoice(key: 'currency_cny', label: '人民币', group: '财务', icon: QingheIcons.pickerCurrencyCny),
    QingheIconChoice(key: 'trending_up', label: '投资', group: '财务', icon: QingheIcons.pickerTrendingUp),
    QingheIconChoice(key: 'chart_line_up', label: '收益', group: '财务', icon: QingheIcons.pickerChartLineUp),
    QingheIconChoice(key: 'calculator', label: '计算', group: '财务', icon: QingheIcons.pickerCalculator),
    QingheIconChoice(key: 'transfer', label: '转账', group: '财务', icon: QingheIcons.pickerTransfer),
    QingheIconChoice(key: 'refund', label: '退款', group: '财务', icon: QingheIcons.pickerRefund),
    QingheIconChoice(key: 'utilities', label: '水电网', group: '生活服务', icon: QingheIcons.pickerUtilities),
    QingheIconChoice(key: 'phone', label: '通讯', group: '生活服务', icon: QingheIcons.pickerPhone),
    QingheIconChoice(key: 'repair', label: '维修', group: '生活服务', icon: QingheIcons.pickerRepair),
    QingheIconChoice(key: 'laundry', label: '洗护', group: '生活服务', icon: QingheIcons.pickerLaundry),
    QingheIconChoice(key: 'delivery', label: '配送', group: '生活服务', icon: QingheIcons.pickerDelivery),
    QingheIconChoice(key: 'security', label: '保险安全', group: '生活服务', icon: QingheIcons.pickerSecurity),
    QingheIconChoice(key: 'umbrella', label: '雨具', group: '生活服务', icon: QingheIcons.pickerUmbrella),
    QingheIconChoice(key: 'sun', label: '天气', group: '生活服务', icon: QingheIcons.pickerSun),
    QingheIconChoice(key: 'moon', label: '夜间', group: '生活服务', icon: QingheIcons.pickerMoon),
    QingheIconChoice(key: 'tree', label: '自然', group: '生活服务', icon: QingheIcons.pickerTree),
    QingheIconChoice(key: 'plant', label: '绿植', group: '生活服务', icon: QingheIcons.pickerPlant),
    QingheIconChoice(key: 'potted_plant', label: '盆栽', group: '生活服务', icon: QingheIcons.pickerPottedPlant),
    QingheIconChoice(key: 'globe', label: '国际', group: '生活服务', icon: QingheIcons.pickerGlobe),
    QingheIconChoice(key: 'salary', label: '工资', group: '收入', icon: QingheIcons.pickerSalary),
    QingheIconChoice(key: 'bonus', label: '奖金', group: '收入', icon: QingheIcons.pickerBonus),
    QingheIconChoice(key: 'part_time', label: '兼职', group: '收入', icon: QingheIcons.pickerPartTime),
    QingheIconChoice(key: 'investment', label: '投资收益', group: '收入', icon: QingheIcons.pickerInvestment),
    QingheIconChoice(key: 'red_packet', label: '红包', group: '收入', icon: QingheIcons.pickerRedPacket),
    QingheIconChoice(key: 'award', label: '奖励', group: '收入', icon: QingheIcons.pickerAward),
    QingheIconChoice(key: 'sell', label: '出售', group: '收入', icon: QingheIcons.pickerSell),
    QingheIconChoice(key: 'other_income', label: '其他收入', group: '收入', icon: QingheIcons.pickerOtherIncome),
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
      'gift' || 'card_giftcard' => 'gift',
      'swap_horiz' => 'transfer',
      'redeem' => 'award',
      'currency_exchange' => 'refund',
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
