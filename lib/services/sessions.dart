import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config.dart';
import 'app_store.dart';
import 'local_sync.dart';
import 'room_sync.dart';

// Online and offline groups share these two interfaces, so the screens do not
// care which kind of group they are showing.

/// The phone that controls what everyone sees.
abstract class HostSession {
  /// Used to remember the chosen sequence.
  String get id;

  /// The Aarti everyone sees, or null if the group has ended.
  Future<String?> currentAartiId();

  Future<void> show(String aartiId);

  Future<void> end();
}

class OnlineHostSession extends HostSession {
  OnlineHostSession(this.code, this.hostId);

  final String code;
  final String hostId;

  @override
  String get id => code;

  @override
  Future<String?> currentAartiId() => fetchRoomAartiId(code);

  @override
  Future<void> show(String aartiId) =>
      syncAartiToRoom(roomCode: code, hostId: hostId, aartiId: aartiId);

  @override
  Future<void> end() async {
    await dismissRoom(roomCode: code, hostId: hostId);
    await AppStore.instance.clearRoom(code);
  }
}

class OfflineHostSession extends HostSession {
  OfflineHostSession._(this.server);

  /// The offline group this phone is hosting, if any. It keeps running while
  /// you move around the app, until you end it or close the app.
  static final ValueNotifier<OfflineHostSession?> active = ValueNotifier(null);

  static Future<OfflineHostSession> start(String firstAartiId) async {
    final server = LocalHost();
    await server.start(firstAartiId, port: localSyncPort);
    final session = OfflineHostSession._(server);
    active.value = session;
    await AppStore.instance.forgetSequenceChoice(session.id);
    return session;
  }

  final LocalHost server;

  @override
  String get id => 'offline';

  @override
  Future<String?> currentAartiId() async =>
      server.isRunning ? server.aartiId : null;

  @override
  Future<void> show(String aartiId) async => server.show(aartiId);

  @override
  Future<void> end() async {
    await server.stop();
    active.value = null;
    await AppStore.instance.forgetSequenceChoice(id);
  }
}

/// The group this phone is hosting right now, if any.
HostSession? currentHostSession() {
  final offline = OfflineHostSession.active.value;
  if (offline != null) return offline;

  final room = AppStore.instance.room.value;
  if (room != null && room.isHost) {
    return OnlineHostSession(room.code, room.hostId!);
  }
  return null;
}

/// A phone that only follows the host.
abstract class MemberSession extends ChangeNotifier {
  String? aartiId;
  bool connected = false;
  bool ended = false;

  String get title;

  /// Ask for the latest state, for example after returning to the app.
  Future<void> refresh();

  bool _disposed = false;

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class OnlineMemberSession extends MemberSession {
  OnlineMemberSession(this.code) {
    _channel = watchRoom(
      code,
      onChange: (id, isActive) {
        _liveUpdates++;
        if (isActive) {
          aartiId = id;
          connected = true;
        } else {
          ended = true;
        }
        _changed();
      },
      onStatus: (live) {
        connected = live;
        _changed();
        // Catch up on anything missed while disconnected.
        if (live) refresh();
      },
    );
    // Safety net in case a live update gets lost.
    _poll = Timer.periodic(const Duration(seconds: 10), (_) => refresh());
    refresh();
  }

  final String code;
  late final RealtimeChannel _channel;
  late final Timer _poll;
  int _liveUpdates = 0;

  @override
  String get title => 'Group $code';

  @override
  Future<void> refresh() async {
    if (_disposed || ended) return;
    final before = _liveUpdates;
    try {
      final id = await fetchRoomAartiId(code);
      // A newer live update arrived while we were asking: keep that one.
      if (before != _liveUpdates) return;
      if (id == null) {
        ended = true;
      } else {
        aartiId = id;
        connected = true;
      }
    } catch (_) {
      connected = false;
    }
    _changed();
  }

  @override
  void dispose() {
    _poll.cancel();
    supabase.removeChannel(_channel);
    super.dispose();
  }
}

class OfflineMemberSession extends MemberSession {
  OfflineMemberSession(String address)
    : _member = LocalMember(address, port: localSyncPort) {
    _subscription = _member.changes.listen((_) {
      aartiId = _member.aartiId ?? aartiId;
      connected = _member.status == LocalStatus.connected;
      ended = _member.status == LocalStatus.ended;
      _changed();
    });
    _member.connect();
  }

  final LocalMember _member;
  late final StreamSubscription<void> _subscription;

  @override
  String get title => 'Offline group';

  @override
  Future<void> refresh() => _member.connect();

  @override
  void dispose() {
    _subscription.cancel();
    _member.close();
    super.dispose();
  }
}
