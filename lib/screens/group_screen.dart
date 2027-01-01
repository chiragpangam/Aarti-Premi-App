import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../data/aarti_data.dart';
import '../services/app_store.dart';
import '../services/room_sync.dart';
import '../services/sessions.dart';
import '../widgets/common.dart';
import 'host_screen.dart';
import 'member_screen.dart';

/// Start or join a group, with or without internet.
class GroupScreen extends StatefulWidget {
  const GroupScreen({super.key, this.offlineOnly = false});

  /// Used when an online group is already saved but there is no internet.
  final bool offlineOnly;

  @override
  State<GroupScreen> createState() => _GroupScreenState();
}

class _GroupScreenState extends State<GroupScreen> {
  final _code = TextEditingController();
  late final _address = TextEditingController(
    text: AppStore.instance.lastHostAddress,
  );
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (error) {
      if (mounted) showMessage(context, describeError(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // Replaces this screen, so the back arrow goes straight to Home.
  void _replaceWith(Widget screen) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(builder: (context) => screen),
    );
  }

  Future<void> _create() => _run(() async {
    final room = await createRoom(aartis.first.id);
    await AppStore.instance.saveHostRoom(room.code, room.hostId);
    if (!mounted) return;
    _replaceWith(
      HostScreen(session: OnlineHostSession(room.code, room.hostId)),
    );
  });

  Future<void> _join() => _run(() async {
    final code = _code.text.trim().toUpperCase();
    if (code.length != 5) {
      showMessage(context, 'Enter the 5-character room code.');
      return;
    }
    final aartiId = await fetchRoomAartiId(code);
    if (!mounted) return;
    if (aartiId == null) {
      showMessage(context, 'No active group has the code $code.');
      return;
    }
    await AppStore.instance.saveMemberRoom(code);
    if (!mounted) return;
    _replaceWith(MemberScreen(createSession: () => OnlineMemberSession(code)));
  });

  Future<void> _hostOffline() => _run(() async {
    try {
      final session = await OfflineHostSession.start(aartis.first.id);
      if (mounted) _replaceWith(HostScreen(session: session));
    } catch (_) {
      if (mounted) {
        showMessage(context, 'Could not start the offline group.');
      }
    }
  });

  Future<void> _joinOffline() => _run(() async {
    final address = _address.text.trim();
    if (!RegExp(r'^\d{1,3}(\.\d{1,3}){3}$').hasMatch(address)) {
      showMessage(context, "Enter the host's address, like 192.168.43.1");
      return;
    }
    await AppStore.instance.saveHostAddress(address);
    if (!mounted) return;
    _replaceWith(
      MemberScreen(createSession: () => OfflineMemberSession(address)),
    );
  });

  Widget _heading(String title, String help) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(help),
        const SizedBox(height: 14),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Group Aarti')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (_busy) const LinearProgressIndicator(),
          if (!widget.offlineOnly) ...[
            _heading(
              'With internet',
              'The host shares a 5-character code. Works from anywhere.',
            ),
            FilledButton.icon(
              onPressed: _busy ? null : _create,
              icon: const Icon(Icons.add),
              label: const Text('Create group'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _code,
              maxLength: 5,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Room code',
                border: OutlineInputBorder(),
                counterText: '',
              ),
              onSubmitted: (_) => _join(),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _busy ? null : _join,
              icon: const Icon(Icons.login),
              label: const Text('Join group'),
            ),
            const Divider(height: 48),
          ],
          // Web browsers cannot run the offline mode.
          if (!kIsWeb) ...[
            _heading(
              'Without internet',
              "Everyone connects to the same Wi-Fi, or to the host phone's hotspot.",
            ),
            FilledButton.tonalIcon(
              onPressed: _busy ? null : _hostOffline,
              icon: const Icon(Icons.wifi_tethering),
              label: const Text('Host offline group'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _address,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: "Host's address",
                hintText: '192.168.43.1',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _busy ? null : _joinOffline,
              icon: const Icon(Icons.wifi),
              label: const Text('Join offline group'),
            ),
          ],
        ],
      ),
    );
  }
}
