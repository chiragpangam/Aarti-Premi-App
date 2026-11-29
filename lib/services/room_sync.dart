import 'package:supabase_flutter/supabase_flutter.dart';

final supabase = Supabase.instance.client;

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
      .maybeSingle();

  if (result == null) {
    throw Exception('Active room was not found.');
  }
}