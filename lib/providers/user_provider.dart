import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../services/supabase_service.dart';
import 'activity_provider.dart';

part 'user_provider.g.dart';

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
