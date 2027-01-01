import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

// Everything that talks to Supabase (online groups) is in this file.

SupabaseClient get supabase => Supabase.instance.client;

/// Gives up on a slow network, so buttons never stay stuck.
const Duration _patience = Duration(seconds: 10);

/// The Aarti an active room is showing, or null if the room has ended.
/// Throws if the server cannot be reached.
Future<String?> fetchRoomAartiId(String code) async {
  final row = await supabase
      .from('rooms')
      .select('current_aarti_id')
      .eq('room_code', code)
      .eq('is_active', true)
      .maybeSingle()
      .timeout(_patience);

  if (row == null) return null;
  return row['current_aarti_id'] as String? ?? '';
}

/// Creates a room that only this phone can control.
Future<({String code, String hostId})> createRoom(String firstAartiId) async {
  // Only hosts sign in (anonymously: no login screen). The database rules let
  // only this identity change the room. Members never sign in.
  var user = supabase.auth.currentUser;
  user ??= (await supabase.auth.signInAnonymously()).user;
  if (user == null) {
    throw const AuthException('Could not sign in. Check your internet.');
  }
  final hostId = user.id;

  // Remove any room this phone left behind earlier.
  await supabase.from('rooms').delete().eq('host_id', hostId);

  const letters = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final random = Random.secure();

  for (var attempt = 1; ; attempt++) {
    final code = List.generate(
      5,
      (_) => letters[random.nextInt(letters.length)],
    ).join();

    try {
      await supabase.from('rooms').insert({
        'room_code': code,
        'host_id': hostId,
        'current_aarti_id': firstAartiId,
        'is_active': true,
      });
      return (code: code, hostId: hostId);
    } on PostgrestException catch (e) {
      // 23505 = the code is already taken, so try another one.
      if (e.code != '23505' || attempt >= 5) rethrow;
    }
  }
}

Future<void> syncAartiToRoom({
  required String roomCode,
  required String hostId,
  required String aartiId,
}) async {
  final result = await supabase
      .from('rooms')
      .update({'current_aarti_id': aartiId})
      .eq('room_code', roomCode)
      .eq('host_id', hostId)
      .eq('is_active', true)
      .select('id')
      .maybeSingle()
      .timeout(_patience);

  if (result == null) {
    throw Exception('Active room was not found.');
  }
}

Future<void> dismissRoom({
  required String roomCode,
  required String hostId,
}) async {
  // Mark it inactive first, so members are told the group ended.
  await supabase
      .from('rooms')
      .update({'is_active': false})
      .eq('room_code', roomCode)
      .eq('host_id', hostId);

  // Give them a moment to receive that, then remove the row.
  await Future<void>.delayed(const Duration(seconds: 3));

  await supabase
      .from('rooms')
      .delete()
      .eq('room_code', roomCode)
      .eq('host_id', hostId);
}

/// Live changes of one room. Stop with supabase.removeChannel.
RealtimeChannel watchRoom(
  String code, {
  required void Function(String aartiId, bool isActive) onChange,
  required void Function(bool live) onStatus,
}) {
  return supabase
      .channel('room-$code-${DateTime.now().microsecondsSinceEpoch}')
      .onPostgresChanges(
        event: PostgresChangeEvent.update,
        schema: 'public',
        table: 'rooms',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'room_code',
          value: code,
        ),
        callback: (payload) {
          final row = payload.newRecord;
          if (row['room_code'] != code) return;
          onChange(
            row['current_aarti_id'] as String? ?? '',
            row['is_active'] as bool? ?? true,
          );
        },
      )
      .subscribe(
        (status, error) =>
            onStatus(status == RealtimeSubscribeStatus.subscribed),
      );
}
