import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// This channel exists only inside the interactive iOS simulator test host.
/// The host returns an identifier only for a verified, current Xcode purchase.
abstract final class LocalStoreKit {
  static bool get enabled =>
      kDebugMode &&
      defaultTargetPlatform == TargetPlatform.iOS &&
      const bool.fromEnvironment('DEENIFIED_INTERACTIVE_STOREKIT');

  static const _channel = MethodChannel('deenified/interactive_storekit');
  static const monthly = 'df_11.99_1m';
  static const yearly = 'df_59.99_1y';

  static Future<Map<String, String>> prices() async {
    if (!enabled) return const {};
    try {
      return await _channel.invokeMapMethod<String, String>('prices') ??
          const {};
    } on MissingPluginException {
      return const {};
    } on PlatformException {
      return const {};
    }
  }

  static Future<String?> current() async {
    if (!enabled) return null;
    try {
      final plan = await _channel.invokeMethod<String>('current');
      return plan == monthly || plan == yearly ? plan : null;
    } on MissingPluginException {
      return null;
    }
  }

  static Future<bool> purchase(String product) async {
    if (!enabled || (product != monthly && product != yearly)) return false;
    final plan = await _channel.invokeMethod<String>('purchase', product);
    return plan == product;
  }
}
