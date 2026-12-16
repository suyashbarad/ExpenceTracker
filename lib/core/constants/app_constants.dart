import 'package:flutter/material.dart';

class AppConstants {
  AppConstants._();

  static const String appName = 'PaisaTrack';
  static const String dbName = 'paisatrack.db';
  static const int dbVersion = 1;
  static const int backupSchemaVersion = 1;
  static const String widgetChannelName = 'com.paisatrack.app/widget';

  static const String globalBudgetKey = 'GLOBAL';
  static const String defaultCurrencySymbol = '₹';

  static const List<String> paymentMethods = [
    'UPI',
    'Cash',
    'Card',
    'Bank',
  ];

  static const List<String> transactionTypes = [
    'expense',
    'income',
    'transfer',
  ];

  static const List<String> currencyOptions = [
    '₹',
    '\$',
    '€',
    '£',
    '¥',
  ];
}

class AppIcons {
  AppIcons._();

  static const Map<int, IconData> registry = {
    1: Icons.restaurant_rounded,
    2: Icons.flight_takeoff_rounded,
    3: Icons.local_gas_station_rounded,
    4: Icons.shopping_bag_rounded,
    5: Icons.school_rounded,
    6: Icons.movie_rounded,
    7: Icons.receipt_long_rounded,
    8: Icons.favorite_rounded,
    9: Icons.category_rounded,
    10: Icons.payments_rounded,
    11: Icons.work_rounded,
    12: Icons.trending_up_rounded,
    13: Icons.card_giftcard_rounded,
    14: Icons.account_balance_wallet_rounded,
    15: Icons.home_rounded,
    16: Icons.directions_car_rounded,
    17: Icons.coffee_rounded,
    18: Icons.fitness_center_rounded,
    19: Icons.pets_rounded,
    20: Icons.devices_rounded,
    21: Icons.child_care_rounded,
    22: Icons.music_note_rounded,
    23: Icons.swap_horiz_rounded,
    24: Icons.savings_rounded,
  };

  static IconData fromCode(int code) {
    return registry[code] ?? Icons.category_rounded;
  }
}
