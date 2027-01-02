import 'dart:io';
import 'package:flutter/services.dart';
import '../art/brand.dart';

/// The icon on the home screen, which only an iPhone lets an app change. The
/// other side is `Icons` in `ios/Runner/AppDelegate.swift`.
class HomeIcon {
  static const _channel = MethodChannel('dibs/icon');

  static bool get canChange => Platform.isIOS;

  static Future<AppIconStyle> now() async {
    final asset = await _channel.invokeMethod<String>('now');
    return AppIconStyle.values.firstWhere(
      (s) => s.asset == asset,
      orElse: () => AppIconStyle.lime,
    );
  }

  /// Throws a [PlatformException] when the phone refuses.
  static Future<void> set(AppIconStyle style) =>
      _channel.invokeMethod<void>('set', style.asset);
}
