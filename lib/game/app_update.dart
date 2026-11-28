import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A new version waiting on the Play Store: the game says so at launch, and Google installs it
/// without leaving the game. Android only; a game installed outside the Play Store never hears of one.
class AppUpdate {
  AppUpdate._();

  static const _channel = MethodChannel('chacha243/update');
  static const _asked = 'chacha243.update_asked';

  /// True when a new version waits on the Play Store: checked at every launch, so every pilot updates.
  static Future<bool> due() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    try {
      if (await _channel.invokeMethod<bool>('check') != true) return false;
      final p = await SharedPreferences.getInstance();
      await p.setInt(_asked, DateTime.now().millisecondsSinceEpoch);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Google's own screen: download, install, restart. True when Google's screen opened.
  static Future<bool> start() async {
    try {
      return await _channel.invokeMethod<bool>('start') ?? false;
    } catch (_) {
      return false;
    }
  }
}
