import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/app_constants.dart';

class PreferencesService {
  static const _keyThemeMode = 'theme_mode';
  static const _keyCurrencySymbol = 'currency_symbol';
  static const _keyLastOpenedMonth = 'last_opened_month';

  SharedPreferences? _prefs;

  Future<SharedPreferences> get _instance async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  Future<ThemeMode> getThemeMode() async {
    final prefs = await _instance;
    final raw = prefs.getString(_keyThemeMode) ?? 'system';
    switch (raw) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final prefs = await _instance;
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await prefs.setString(_keyThemeMode, value);
  }

  Future<String> getCurrencySymbol() async {
    final prefs = await _instance;
    return prefs.getString(_keyCurrencySymbol) ??
        AppConstants.defaultCurrencySymbol;
  }

  Future<void> setCurrencySymbol(String symbol) async {
    final prefs = await _instance;
    await prefs.setString(_keyCurrencySymbol, symbol);
  }

  Future<String?> getLastOpenedMonth() async {
    final prefs = await _instance;
    return prefs.getString(_keyLastOpenedMonth);
  }

  Future<void> setLastOpenedMonth(String yearMonth) async {
    final prefs = await _instance;
    await prefs.setString(_keyLastOpenedMonth, yearMonth);
  }
}
