import 'package:flutter/foundation.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Helper aman untuk menjaga layar tetap menyala selama timer diskusi aktif.
class WakelockHelper {
  WakelockHelper._();

  static Future<void> enable() async {
    try {
      await WakelockPlus.enable();
    } catch (e) {
      debugPrint('WakelockHelper.enable gagal: $e');
    }
  }

  static Future<void> disable() async {
    try {
      await WakelockPlus.disable();
    } catch (e) {
      debugPrint('WakelockHelper.disable gagal: $e');
    }
  }
}
