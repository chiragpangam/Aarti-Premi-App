import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/aarti_data.dart';
import '../models/aarti.dart';
import '../services/app_store.dart';
import '../services/library.dart';
import '../services/local_sync.dart';
import '../services/sessions.dart';
import '../widgets/common.dart';
import 'reader_screen.dart';

/// Controls what every member sees.
class HostScreen extends StatefulWidget {
  const HostScreen({super.key, required this.session});

  final HostSession session;

  @override
  State<HostScreen> createState() => _HostScreenState();
}

class _HostScreenState extends State<HostScreen> {
  String? _aartiId; // What everyone sees.
  List<Aarti> _list = aartis; // What Previous and Next walk through.
  String? _sequenceName;
  int _position = 0; // Last place in _list.
  bool _loading = true;
  bool _busy = false;
  bool _ending = false;
  List<String> _addresses = const [];

  @override
  void initState() {
    super.initState();
    _load();
    _loadAddresses();
  }

  Future<void> _load() async {
    final session = widget.session;
    final store = AppStore.instance;
    try {
      final id = await session.currentAartiId();
      if (id == null) {
        if (session is OnlineHostSession) await store.clearRoom(session.code);
        if (!mounted) return;
        showMessage(context, 'This group has ended.');
        Navigator.pop(context);
        return;
      }
      if (!mounted) return;

      // Bring back the sequence chosen earlier for this group.
      var list = aartis;
      String? sequenceName;
      final chosen = store.chosenSequence(session.id);
      for (final sequence in store.loadSequences()) {
        if (sequence.name != chosen) continue;
        final items = aartisOfSequence(sequence);
        if (items.isNotEmpty) {
          list = items;
          sequenceName = chosen;
        }
        break;
      }

      final index = list.indexWhere((aarti) => aarti.id == id);
      setState(() {
        _aartiId = id;
        _list = list;
        _sequenceName = sequenceName;
        _position = index >= 0
            ? index
            : store.chosenPosition(session.id).clamp(0, list.length - 1);
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      showMessage(context, describeError(error));
    }
  }

  Future<void> _loadAddresses() async {
    if (widget.session is! OfflineHostSession) return;
    final addresses = await localAddresses();
    if (mounted) setState(() => _addresses = addresses);
  }

  /// Shows [aarti] to everyone. Returns false if that failed.
  Future<bool> _share(Aarti aarti) async {
    setState(() => _busy = true);
    try {
      await widget.session.show(aarti.id);
      if (!mounted) return false;
      setState(() => _aartiId = aarti.id);
      return true;
    } catch (error) {
      if (mounted) {
        showMessage(context, 'Could not change it: ${describeError(error)}');
      }
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveChoice() => AppStore.instance.saveSequenceChoice(
    widget.session.id,
    _sequenceName,
    _position,
  );

  Future<void> _goTo(int index) async {
    if (_busy) return;
    if (!await _share(_list[index])) return;
    setState(() => _position = index);
    await _saveChoice();
  }

  Future<void> _chooseSequence() async {
    final saved = AppStore.instance.loadSequences();
    if (saved.isEmpty) {
      showMessage(
        context,
        'No sequences yet. Create one from the home screen.',
      );
      return;
    }

    // -1 means all Aartis.
    final choice = await showModalBottomSheet<int>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              leading: const Icon(Icons.library_music),
              title: const Text('All Aartis'),
              onTap: () => Navigator.pop(context, -1),
            ),
            for (var i = 0; i < saved.length; i++)
              ListTile(
                leading: const Icon(Icons.playlist_play),
                title: Text(saved[i].name),
                subtitle: Text('${saved[i].aartiIds.length} Aartis'),
                onTap: () => Navigator.pop(context, i),
              ),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;

    if (choice == -1) {
      final index = aartis.indexWhere((aarti) => aarti.id == _aartiId);
      setState(() {
        _list = aartis;
        _sequenceName = null;
        _position = index >= 0 ? index : 0;
      });
      await _saveChoice();
      return;
    }

    final items = aartisOfSequence(saved[choice]);
    if (items.isEmpty) {
      showMessage(context, 'None of its Aartis are in this app.');
      return;
    }
    // Members jump to the first Aarti of the sequence.
    if (!await _share(items.first)) return;
    setState(() {
      _list = items;
      _sequenceName = saved[choice].name;
      _position = 0;
    });
    await _saveChoice();
  }

  Future<void> _openLyrics(Aarti current) async {
    var list = _list;
    var index = list.indexWhere((aarti) => aarti.id == current.id);
    if (index < 0) {
      list = [current];
      index = 0;
    }
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (context) =>
            ReaderScreen(list: list, initialIndex: index, host: widget.session),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _endGroup() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('End the group?'),
        content: const Text('Members will stop following you.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('End group'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _busy = true;
      _ending = true;
    });
    try {
      await widget.session.end();
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _ending = false;
      });
      showMessage(context, 'Could not end it: ${describeError(error)}');
    }
  }

  Widget _joinCard() {
    final session = widget.session;
    const big = TextStyle(fontSize: 30, fontWeight: FontWeight.bold);

    final List<Widget> children;
    if (session is OnlineHostSession) {
      children = [
        const Text('Room code'),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(session.code, style: big.copyWith(letterSpacing: 5)),
            IconButton(
              tooltip: 'Copy code',
              icon: const Icon(Icons.copy),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: session.code));
                showMessage(context, 'Room code copied');
              },
            ),
          ],
        ),
      ];
    } else {
      final server = (session as OfflineHostSession).server;
      children = [
        const Text(
          "Members join your phone's hotspot (or the same Wi-Fi), then enter:",
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        for (final address in _addresses) SelectableText(address, style: big),
        if (_addresses.isEmpty)
          const Text('No address yet. Turn on your hotspot, then refresh.'),
        TextButton.icon(
          onPressed: _loadAddresses,
          icon: const Icon(Icons.refresh),
          label: const Text('Refresh address'),
        ),
        StreamBuilder<int>(
          stream: server.memberCounts,
          initialData: server.memberCount,
          builder: (context, snapshot) =>
              Text('Members connected: ${snapshot.data}'),
        ),
      ];
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: children),
      ),
    );
  }

  List<Widget> _controls() {
    final current = aartiById(_aartiId);
    final index = _list.indexWhere((aarti) => aarti.id == _aartiId);
    // The host may have opened an Aarti that is not in the sequence.
    // Then Next continues the sequence and Previous goes back to it.
    final previous = index >= 0 ? index - 1 : _position;
    final next = index >= 0 ? index + 1 : _position + 1;

    return [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              const Text('Everyone sees'),
              const SizedBox(height: 6),
              Text(
                current?.name ?? 'Nothing yet',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.tonalIcon(
                onPressed: current == null ? null : () => _openLyrics(current),
                icon: const Icon(Icons.menu_book),
                label: const Text('Open lyrics'),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),
      OutlinedButton.icon(
        onPressed: _busy ? null : _chooseSequence,
        icon: const Icon(Icons.playlist_play),
        label: Text(
          _sequenceName == null
              ? 'Start a sequence'
              : 'Sequence: $_sequenceName (change)',
        ),
      ),
      const SizedBox(height: 10),
      Text(
        index >= 0
            ? 'Aarti ${index + 1} of ${_list.length}'
            : 'Extra Aarti. Next continues your list.',
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: !_busy && previous >= 0 && previous < _list.length
                  ? () => _goTo(previous)
                  : null,
              icon: const Icon(Icons.arrow_back),
              label: const Text('Previous'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton.icon(
              onPressed: !_busy && next < _list.length
                  ? () => _goTo(next)
                  : null,
              icon: const Icon(Icons.arrow_forward),
              label: const Text('Next'),
            ),
          ),
        ],
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final offline = widget.session is OfflineHostSession;

    return KeepScreenOn(
      child: Scaffold(
        appBar: AppBar(title: Text(offline ? 'Offline group' : 'Your group')),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  _joinCard(),
                  const SizedBox(height: 12),
                  if (_aartiId == null)
                    FilledButton(
                      onPressed: () {
                        setState(() => _loading = true);
                        _load();
                      },
                      child: const Text('Try again'),
                    )
                  else
                    ..._controls(),
                  const SizedBox(height: 36),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Theme.of(context).colorScheme.error,
                    ),
                    onPressed: _busy ? null : _endGroup,
                    icon: const Icon(Icons.group_off),
                    label: Text(_ending ? 'Ending…' : 'End group'),
                  ),
                ],
              ),
      ),
    );
  }
}
