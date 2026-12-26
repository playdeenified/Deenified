import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth_provider.dart';

final readingUserProvider = Provider<String?>((ref) {
  final auth = ref.watch(authProvider).asData;
  return auth == null
      ? ref.watch(currentUserProvider)?.id
      : auth.value.session?.user.id;
});

final readingProgressProvider = ChangeNotifierProvider<ReadingProgress>((ref) {
  return ReadingProgress(ref.watch(readingUserProvider));
});

/// The ayah's top edge relative to the reader viewport preserves a partial
/// verse without storing a screenshot or assuming all verses are the same size.
class ReadingPlace {
  const ReadingPlace({
    required this.surahId,
    required this.name,
    this.ayah,
    this.top = 0,
    this.expanded = const [],
    this.listening = false,
  });

  final int surahId;
  final String name;
  final int? ayah;
  final double top;
  final List<int> expanded;
  final bool listening;

  ReadingPlace get chapterOnly => ReadingPlace(surahId: surahId, name: name);

  Map<String, Object> toJson() => {
        'surah': surahId,
        'name': name,
        if (ayah != null) ...{
          'ayah': ayah!,
          'top': top,
          'expanded': expanded,
          'listening': listening,
        },
      };

  static ReadingPlace? decode(Object? json) {
    if (json is! Map) return null;
    final id = json['surah'];
    final name = json['name'];
    if (id is! int ||
        id < 1 ||
        id > 114 ||
        name is! String ||
        name.trim().isEmpty) {
      return null;
    }
    final ayah = json['ayah'];
    if (ayah is! int || ayah < 1 || ayah > 286) {
      return ReadingPlace(surahId: id, name: name);
    }
    final top = json['top'];
    final expanded = json['expanded'];
    return ReadingPlace(
      surahId: id,
      name: name,
      ayah: ayah,
      top: top is num && top.isFinite && top.abs() < 50000 ? top.toDouble() : 0,
      expanded: expanded is List
          ? expanded.whereType<int>().where((v) => v >= 1 && v <= 286).toList()
          : const [],
      listening: json['listening'] == true,
    );
  }
}

class ReaderLaunch {
  const ReaderLaunch(this.place, {this.recover = false});
  final ReadingPlace place;
  final bool recover;
}

/// A single account-scoped record keeps the confirmed Home card separate from
/// an unfinished reading session. Resolve both fields with a single write.
class ReadingProgress extends ChangeNotifier {
  ReadingProgress(String? userId)
      : _key = userId == null ? null : 'reader.progress.v1.$userId' {
    ready = _load();
  }

  final String? _key;
  late final Future<void> ready;
  Future<void> _writes = Future.value();
  ReadingPlace? _last;
  ReadingPlace? _recovery;
  bool _disposed = false;

  ReadingPlace? get last => _last;

  ReadingPlace? takeRecovery() {
    final value = _recovery;
    _recovery = null;
    return value;
  }

  Future<void> _load() async {
    if (_key == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (_disposed || raw == null) return;
      final record = jsonDecode(raw) as Map;
      _last = ReadingPlace.decode(record['last']);
      final draft = ReadingPlace.decode(record['pending']);
      if (draft?.ayah != null) _recovery = draft;
      notifyListeners();
    } catch (_) {
      // Unavailable storage or an invalid bookmark must not block reading.
    }
  }

  Future<bool> checkpoint(ReadingPlace place) => _write(place, pending: true);

  Future<bool> finish(ReadingPlace place, {required bool save}) =>
      _write(save ? place : place.chapterOnly, pending: false);

  Future<bool> _write(ReadingPlace place, {required bool pending}) {
    final operation = _writes.then((_) async {
      await ready;
      if (_disposed) return false;
      try {
        if (_key != null) {
          final prefs = await SharedPreferences.getInstance();
          final data = jsonEncode({
            'last': pending ? _last : place,
            if (pending) 'pending': place,
          });
          if (!await prefs.setString(_key, data)) return false;
        }
        if (!pending && !_disposed) {
          _last = place;
          _recovery = null;
          notifyListeners();
        }
        return true;
      } catch (_) {
        return false;
      }
    });
    _writes = operation.then((_) {});
    return operation;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
