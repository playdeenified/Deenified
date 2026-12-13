import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/supabase_service.dart';

/// Provider for quiz questions for a surah
final quizQuestionsProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, int>((ref, surahId) {
  return SupabaseService.instance.getSurahQuizQuestions(surahId);
});

/// Provider for practice questions by category (fiqh, seerah, etc.)
final practiceQuestionsProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>((ref, category) {
  return SupabaseService.instance.getPracticeQuestions(category);
});

/// Provider for today's daily challenge
final todayDailyChallengeProvider =
    FutureProvider.autoDispose<Map<String, dynamic>?>((ref) {
  return SupabaseService.instance.getTodayDailyChallenge();
});
