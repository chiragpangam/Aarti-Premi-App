import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/aarti_sequence.dart';

/// The online group this phone is part of.
class SavedRoom {
  const SavedRoom(this.code, {this.hostId});

  final String code;

  /// Only the host has an id. Members never get one.
  final String? hostId;

  bool get isHost => hostId != null;
}

/// Everything saved on this phone. The storage keys are the same as in the
/// earlier version, so favorites, sequences and rooms are kept.
class AppStore {
  AppStore._(this._prefs)
    : favorites = ValueNotifier(
        (_prefs.getStringList('favoriteAartis') ?? []).toSet(),
      ),
      room = ValueNotifier(_readRoom(_prefs)),
      lyricsSize = ValueNotifier(_prefs.getDouble('lyricsFontSize') ?? 22);

  static late final AppStore instance;

  static Future<void> init() async {
    instance = AppStore._(await SharedPreferences.getInstance());
  }

  final SharedPreferences _prefs;

  // ---------------------------------------------------------- favorites

  final ValueNotifier<Set<String>> favorites;

  Future<void> toggleFavorite(String id) async {
    // A new set, so every heart on screen redraws.
    final next = {...favorites.value};
    if (!next.remove(id)) next.add(id);
    favorites.value = next;
    await _prefs.setStringList('favoriteAartis', next.toList());
  }

  // ---------------------------------------------------------- sequences

  List<AartiSequence> loadSequences() {
    final result = <AartiSequence>[];
    for (final item in _prefs.getStringList('aartiSequences') ?? <String>[]) {
      try {
        result.add(
          AartiSequence.fromJson(jsonDecode(item) as Map<String, dynamic>),
        );
      } catch (_) {
        // Skip a damaged entry instead of losing all of them.
      }
    }
    return result;
  }

  Future<void> saveSequences(List<AartiSequence> sequences) async {
    await _prefs.setStringList('aartiSequences', [
      for (final sequence in sequences) jsonEncode(sequence.toJson()),
    ]);
  }

  // ---------------------------------------------------------- online room

  final ValueNotifier<SavedRoom?> room;

  static SavedRoom? _readRoom(SharedPreferences prefs) {
    final code = prefs.getString('activeRoomCode');
    final hostId = prefs.getString('activeHostId');
    // Rooms saved by the first version have no role: they are host rooms.
    final role =
        prefs.getString('activeRole') ?? (hostId != null ? 'host' : null);

    if (code == null || role == null) return null;
    if (role == 'member') return SavedRoom(code);
    return hostId == null ? null : SavedRoom(code, hostId: hostId);
  }

  Future<void> saveHostRoom(String code, String hostId) async {
    await _prefs.setString('activeRoomCode', code);
    await _prefs.setString('activeHostId', hostId);
    await _prefs.setString('activeRole', 'host');
    room.value = SavedRoom(code, hostId: hostId);
  }

  Future<void> saveMemberRoom(String code) async {
    await _prefs.setString('activeRoomCode', code);
    await _prefs.setString('activeRole', 'member');
    await _prefs.remove('activeHostId');
    room.value = SavedRoom(code);
  }

  /// Forgets the saved room, but only if it is still [code].
  Future<void> clearRoom(String code) async {
    if (room.value?.code != code) return;
    room.value = null;
    await _prefs.remove('activeRoomCode');
    await _prefs.remove('activeHostId');
    await _prefs.remove('activeRole');
    await forgetSequenceChoice(code);
  }

  // ------------------------------------------- the host's chosen sequence

  String? chosenSequence(String groupId) =>
      _prefs.getString('activeSequence_$groupId');

  int chosenPosition(String groupId) =>
      _prefs.getInt('activePosition_$groupId') ?? 0;

  Future<void> saveSequenceChoice(
    String groupId,
    String? name,
    int position,
  ) async {
    if (name == null) {
      await _prefs.remove('activeSequence_$groupId');
    } else {
      await _prefs.setString('activeSequence_$groupId', name);
    }
    await _prefs.setInt('activePosition_$groupId', position);
  }

  Future<void> forgetSequenceChoice(String groupId) async {
    await _prefs.remove('activeSequence_$groupId');
    await _prefs.remove('activePosition_$groupId');
  }

  // ---------------------------------------------------------- preferences

  final ValueNotifier<double> lyricsSize;

  Future<void> changeLyricsSize(double step) async {
    lyricsSize.value = (lyricsSize.value + step).clamp(16.0, 40.0);
    await _prefs.setDouble('lyricsFontSize', lyricsSize.value);
  }

  String get lastHostAddress => _prefs.getString('lastHostAddress') ?? '';

  Future<void> saveHostAddress(String address) =>
      _prefs.setString('lastHostAddress', address);
}
