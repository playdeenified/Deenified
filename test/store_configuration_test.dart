import 'package:deenified/core/constants/store_configuration.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const keys = {
    'REVENUECAT_API_KEY': 'appl_test_key',
    'REVENUECAT_GOOGLE_API_KEY': 'goog_test_key',
  };

  test('Android selects Google SDK key; iOS keeps its existing key', () {
    expect(revenueCatApiKey(keys, TargetPlatform.android), 'goog_test_key');
    expect(revenueCatApiKey(keys, TargetPlatform.iOS), 'appl_test_key');
  });

  test('Android refuses a missing key instead of falling back to Apple', () {
    expect(
      () => revenueCatApiKey(
          {'REVENUECAT_API_KEY': 'appl_test_key'}, TargetPlatform.android),
      throwsStateError,
    );
  });

  test('Android rejects an Apple key in the Google setting', () {
    expect(
      () => revenueCatApiKey({'REVENUECAT_GOOGLE_API_KEY': 'appl_test_key'},
          TargetPlatform.android),
      throwsStateError,
    );
  });

  test('Subscription settings fallback opens the correct store', () {
    expect(subscriptionManagementUrl(TargetPlatform.android),
        'https://play.google.com/store/account/subscriptions');
    expect(subscriptionManagementUrl(TargetPlatform.iOS),
        'https://apps.apple.com/account/subscriptions');
  });
}
