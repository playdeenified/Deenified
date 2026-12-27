import 'package:flutter/foundation.dart';

/// Public SDK keys are store-specific. Never use the Apple key on Android.
String revenueCatApiKey(
    Map<String, String> environment, TargetPlatform platform) {
  final String name;
  final String prefix;
  switch (platform) {
    case TargetPlatform.android:
      name = 'REVENUECAT_GOOGLE_API_KEY';
      prefix = 'goog_';
    case TargetPlatform.iOS:
      name = 'REVENUECAT_API_KEY';
      prefix = 'appl_';
    default:
      throw UnsupportedError('Subscriptions require Android or iOS.');
  }
  final key = environment[name]?.trim() ?? '';
  if (!key.startsWith(prefix) || key.length <= prefix.length) {
    throw StateError('Set $name to the public $prefix SDK key for this app.');
  }
  return key;
}

String subscriptionManagementUrl(TargetPlatform platform) =>
    platform == TargetPlatform.android
        ? 'https://play.google.com/store/account/subscriptions'
        : 'https://apps.apple.com/account/subscriptions';
