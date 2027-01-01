import 'dart:async';
import 'dart:convert';
import 'dart:io';

// Offline groups: the host phone runs a tiny server and members connect to it
// over the same Wi-Fi network or the host's hotspot. No internet needed.
// Members only receive. Anything they send is ignored.

class LocalHost {
  HttpServer? _server;
  final Set<WebSocket> _members = {};
  final StreamController<int> _counts = StreamController<int>.broadcast();
  String _aartiId = '';

  String get aartiId => _aartiId;
  bool get isRunning => _server != null;
  int get memberCount => _members.length;
  Stream<int> get memberCounts => _counts.stream;

  Future<void> start(String firstAartiId, {required int port}) async {
    _aartiId = firstAartiId;
    final server = await HttpServer.bind(InternetAddress.anyIPv4, port);
    _server = server;
    server.listen(_accept);
  }

  Future<void> _accept(HttpRequest request) async {
    try {
      if (!WebSocketTransformer.isUpgradeRequest(request)) {
        request.response.statusCode = HttpStatus.notFound;
        await request.response.close();
        return;
      }
      final member = await WebSocketTransformer.upgrade(request);
      member.pingInterval = const Duration(seconds: 5);
      _members.add(member);
      _countChanged();
      member.add(_message('aarti'));
      member.listen(
        (_) {},
        onError: (_) {},
        onDone: () {
          _members.remove(member);
          _countChanged();
        },
      );
    } catch (_) {
      // A member dropped while connecting. Their phone will try again.
    }
  }

  void show(String aartiId) {
    _aartiId = aartiId;
    _sendToAll('aarti');
  }

  Future<void> stop() async {
    final server = _server;
    if (server == null) return;
    _server = null;

    _sendToAll('end');
    final closing = [for (final member in _members) member.close()];
    _members.clear();
    await Future.wait(
      closing,
    ).timeout(const Duration(seconds: 2), onTimeout: () => const []);
    await server.close(force: true);
    _countChanged();
  }

  String _message(String type) =>
      jsonEncode({'type': type, 'aartiId': _aartiId});

  void _sendToAll(String type) {
    final text = _message(type);
    for (final member in _members.toList()) {
      member.add(text);
    }
  }

  void _countChanged() {
    if (!_counts.isClosed) _counts.add(_members.length);
  }
}

enum LocalStatus { connecting, connected, lost, ended }

class LocalMember {
  LocalMember(this.address, {required this.port});

  final String address;
  final int port;

  final StreamController<void> _changes = StreamController<void>.broadcast();

  /// Fires whenever [status] or [aartiId] changes.
  Stream<void> get changes => _changes.stream;

  LocalStatus status = LocalStatus.connecting;
  String? aartiId;

  WebSocket? _socket;
  Timer? _retry;
  bool _busy = false;
  bool _closed = false;

  Future<void> connect() async {
    if (_closed || _busy || _socket != null) return;
    if (status == LocalStatus.ended) return;
    _busy = true;
    _retry?.cancel();
    _set(LocalStatus.connecting);

    try {
      final socket = await WebSocket.connect(
        'ws://$address:$port',
        customClient: HttpClient()
          ..connectionTimeout = const Duration(seconds: 6),
      );
      if (_closed) {
        await socket.close();
        return;
      }
      socket.pingInterval = const Duration(seconds: 5);
      _socket = socket;
      _set(LocalStatus.connected);
      socket.listen(_receive, onError: (_) {}, onDone: _lost);
    } catch (_) {
      _lost();
    } finally {
      _busy = false;
    }
  }

  void _receive(dynamic data) {
    try {
      final message = jsonDecode(data as String) as Map<String, dynamic>;
      aartiId = message['aartiId'] as String?;
      if (message['type'] == 'end') {
        _set(LocalStatus.ended);
        _socket?.close();
      } else {
        _set(LocalStatus.connected);
      }
    } catch (_) {
      // Ignore anything unexpected.
    }
  }

  void _lost() {
    _socket = null;
    if (_closed || status == LocalStatus.ended) return;
    _set(LocalStatus.lost);
    _retry?.cancel();
    _retry = Timer(const Duration(seconds: 3), connect);
  }

  void _set(LocalStatus next) {
    status = next;
    if (!_changes.isClosed) _changes.add(null);
  }

  Future<void> close() async {
    _closed = true;
    _retry?.cancel();
    _socket?.close();
    await _changes.close();
  }
}

/// This phone's addresses that nearby phones can reach.
Future<List<String>> localAddresses() async {
  final networks = await NetworkInterface.list(type: InternetAddressType.IPv4);
  final result = <String>[];

  for (final network in networks) {
    // Mobile data and VPN links cannot be reached by nearby phones.
    if (RegExp(r'^(rmnet|ccmni|pdp_ip|tun|ppp|v4-)').hasMatch(network.name)) {
      continue;
    }
    for (final address in network.addresses) {
      if (_isPrivate(address.address)) result.add(address.address);
    }
  }

  // Hotspots and home routers usually use 192.168.x.x: show those first.
  int rank(String ip) => ip.startsWith('192.168.') ? 0 : 1;
  result.sort((a, b) => rank(a) - rank(b));
  return result;
}

bool _isPrivate(String ip) {
  final parts = ip.split('.').map(int.parse).toList();
  return parts[0] == 10 ||
      (parts[0] == 192 && parts[1] == 168) ||
      (parts[0] == 172 && parts[1] >= 16 && parts[1] <= 31);
}
