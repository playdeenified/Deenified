import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../services/local_storekit.dart';
import '../services/supabase_service.dart';
import 'activity_provider.dart';
import 'auth_provider.dart';

part 'user_provider.g.dart';

// The simulator preview can visit Home without creating a Supabase user.
// Keep the typed name in this session only.
final simulatorFirstNameProvider = StateProvider<String>(
    (_) => const String.fromEnvironment('DEENIFIED_PREVIEW_FIRST_NAME'));

final homeFirstNameProvider = Provider.autoDispose<String>((ref) {
  final profile = ref.watch(userProfileProvider).valueOrNull;
  final user = ref.watch(currentUserProvider);
  final metadata = user?.userMetadata;
  for (final name in [
    profile?['first_name'],
    metadata?['first_name'],
    metadata?['given_name']
  ]) {
    if (name is String && name.trim().isNotEmpty) return name.trim();
  }
  if (LocalStoreKit.enabled && user == null) {
    return ref.watch(simulatorFirstNameProvider).trim();
  }
  return '';
});

/// Provider for user profile
@riverpod
class UserProfile extends _$UserProfile {
  @override
  Future<Map<String, dynamic>?> build() async {
    return await SupabaseService.instance.getOrCreateUserProfile();
  }

  /// Update user profile
  Future<void> updateProfile(Map<String, dynamic> data) async {
    await SupabaseService.instance.updateUserProfile(data);
    ref.invalidateSelf();
  }
}

/// Provider for current streak.
///
/// Comes from the activity tracker, which shows 0 once a full day has been
/// missed (the raw `current_streak` column can be stale).
@riverpod
int currentStreak(CurrentStreakRef ref) {
  return ref.watch(activityProvider.select((s) => s.currentStreak));
}

/// Provider for longest streak
@riverpod
int longestStreak(LongestStreakRef ref) {
  final profile = ref.watch(userProfileProvider).valueOrNull;
  final remote = (profile?['longest_streak'] as num?)?.toInt() ?? 0;
  final local = ref.watch(activityProvider.select((s) => s.longestStreak));
  return local > remote ? local : remote;
}
