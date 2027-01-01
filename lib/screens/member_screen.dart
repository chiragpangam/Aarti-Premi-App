import 'package:flutter/material.dart';

import '../services/app_store.dart';
import '../services/library.dart';
import '../services/sessions.dart';
import '../widgets/common.dart';

/// Follows the host. Nothing here can change what others see.
class MemberScreen extends StatefulWidget {
  const MemberScreen({super.key, required this.createSession});

  /// Called once. The screen closes the session when it is closed.
  final MemberSession Function() createSession;

  @override
  State<MemberScreen> createState() => _MemberScreenState();
}

class _MemberScreenState extends State<MemberScreen>
    with WidgetsBindingObserver {
  late final MemberSession _session = widget.createSession();
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _session.addListener(_onChange);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Updates can be missed while the phone is locked.
    if (state == AppLifecycleState.resumed) _session.refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _session.removeListener(_onChange);
    _session.dispose();
    super.dispose();
  }

  void _forgetRoom() {
    final session = _session;
    if (session is OnlineMemberSession) {
      AppStore.instance.clearRoom(session.code);
    }
  }

  void _onChange() {
    if (!mounted || _closing) return;

    if (_session.ended) {
      _closing = true;
      _forgetRoom();
      showMessage(context, 'The host has ended the group.');
      // Close any open dialog, then this screen.
      final route = ModalRoute.of(context);
      Navigator.of(context)
        ..popUntil((other) => other == route)
        ..pop();
      return;
    }
    setState(() {});
  }

  Future<void> _leave() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave the group?'),
        content: const Text('You can join again with the same details.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Stay'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || _closing) return;

    _closing = true;
    _forgetRoom();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final aarti = aartiById(_session.aartiId);
    final live = _session.connected;
    final statusColor = live ? Colors.green : Colors.orange;

    return KeepScreenOn(
      child: Scaffold(
        appBar: AppBar(
          title: Text(_session.title),
          actions: [
            const TextSizeButtons(),
            IconButton(
              tooltip: 'Leave group',
              icon: const Icon(Icons.exit_to_app),
              onPressed: _leave,
            ),
          ],
        ),
        body: Column(
          children: [
            Container(
              color: statusColor.withValues(alpha: 0.15),
              padding: const EdgeInsets.all(10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(live ? Icons.wifi : Icons.sync, color: statusColor),
                  const SizedBox(width: 8),
                  Text(live ? 'Following the host' : 'Connecting to the host…'),
                ],
              ),
            ),
            Expanded(
              child: aarti != null
                  ? LyricsView(
                      aarti,
                      footer: [
                        const Text(
                          'The host chooses the Aarti',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontStyle: FontStyle.italic),
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: _leave,
                          icon: const Icon(Icons.exit_to_app),
                          label: const Text('Leave group'),
                        ),
                      ],
                    )
                  : Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Text(
                          _session.aartiId == null
                              ? 'Waiting for the host…'
                              : 'The host opened an Aarti that this app does not have yet. Update the app.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
