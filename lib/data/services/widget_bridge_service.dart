import 'dart:async';
import 'package:flutter/services.dart';

import '../../core/constants/app_constants.dart';

class WidgetBridgeService {
  static const MethodChannel _channel =
      MethodChannel(AppConstants.widgetChannelName);

  final StreamController<String> _quickAddController =
      StreamController<String>.broadcast();

  Stream<String> get quickAddStream => _quickAddController.stream;

  void initialize() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onQuickAdd') {
        final type = call.arguments as String?;
        if (type == 'expense' || type == 'income') {
          _quickAddController.add(type!);
        }
      }
    });
  }

  Future<String?> consumeInitialQuickAdd() async {
    try {
      final result = await _channel.invokeMethod<String>('getInitialQuickAdd');
      if (result == 'expense' || result == 'income') {
        return result;
      }
      return null;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<void> refreshHomeWidgets() async {
    try {
      await _channel.invokeMethod<void>('updateWidgets');
    } on MissingPluginException {
      // Safe no-op on non-Android platforms or widget tests
    } on PlatformException {
      // Safe no-op if widget broadcast fails
    }
  }

  void dispose() {
    _quickAddController.close();
  }
}
