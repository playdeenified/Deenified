import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import 'word_bank.dart';

const minPlayers = 3;
const maxPlayers = 100;

int maxImpostors(int players) => (players - 1) ~/ 2;

/// The only persisted game data is the list of words that have been dealt.
/// No player names or roles are saved.
class ImpostorDeck {
  ImpostorDeck({Random? random}) : _random = random ?? Random();

  static const _key = 'impostor.usedWords.v1';
  final Random _random;
  Set<String>? _used;

  Future<ImpostorWord> draw() async {
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
      _used ??= prefs.getStringList(_key)?.toSet();
    } catch (_) {
      // The in-memory deck also works if storage is unavailable.
    }
    final used = _used ??= <String>{};
    var choices = wordBank.where((card) => !used.contains(card.word)).toList();
    if (choices.isEmpty) {
      final last = used.last;
      used.clear();
      choices = wordBank.where((card) => card.word != last).toList();
    }
    final card = choices[_random.nextInt(choices.length)];
    used.add(card.word);
    try {
      await prefs?.setStringList(_key, used.toList());
    } catch (_) {
      // Continue with this session's history.
    }
    return card;
  }
}

/// A private card contains either a word or the impostor role, never both.
class PlayerCard {
  const PlayerCard._({this.word, this.hint});
  final String? word;
  final String? hint;
  bool get isImpostor => word == null;
}

class ImpostorRound {
  ImpostorRound._(
      this.names, this.answer, this.impostors, this.firstSpeaker, this.hints);

  factory ImpostorRound.deal({
    required List<String> names,
    required int impostorCount,
    required ImpostorWord answer,
    required bool hints,
    int? previousSpeaker,
    Random? random,
  }) {
    RangeError.checkValueInInterval(
        names.length, minPlayers, maxPlayers, 'players');
    RangeError.checkValueInInterval(
        impostorCount, 1, maxImpostors(names.length), 'impostors');
    final rng = random ?? Random();
    final seats = List.generate(names.length, (i) => i)..shuffle(rng);
    // Sample independently of the secret roles. On replay, draw uniformly
    // from the other seats so the same person never opens twice in a row.
    final int firstSpeaker;
    if (previousSpeaker == null) {
      firstSpeaker = rng.nextInt(names.length);
    } else {
      RangeError.checkValidIndex(previousSpeaker, names, 'previousSpeaker');
      firstSpeaker =
          (previousSpeaker + 1 + rng.nextInt(names.length - 1)) % names.length;
    }
    return ImpostorRound._(
      List.unmodifiable(names),
      answer,
      Set.unmodifiable(seats.take(impostorCount)),
      firstSpeaker,
      hints,
    );
  }

  final List<String> names;
  final ImpostorWord answer;
  final Set<int> impostors;
  final int firstSpeaker;
  final bool hints;

  PlayerCard cardFor(int player) {
    RangeError.checkValidIndex(player, names);
    if (impostors.contains(player)) {
      return PlayerCard._(hint: hints ? answer.hint : null);
    }
    return PlayerCard._(word: answer.word);
  }
}

String playerName(String input, int index) =>
    input.trim().isEmpty ? 'Player ${index + 1}' : input.trim();
