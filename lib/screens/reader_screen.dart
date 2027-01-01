import 'package:flutter/material.dart';

import '../models/aarti.dart';
import '../services/sessions.dart';
import '../widgets/common.dart';

/// Opens an Aarti. If this phone hosts a group, everyone sees it too.
Future<void> openReader(
  BuildContext context,
  List<Aarti> list,
  int index,
) async {
  var host = currentHostSession();
  if (host != null) {
    try {
      await host.show(list[index].id);
    } catch (error) {
      // Still open it: the host must be able to read without internet.
      host = null;
      if (context.mounted) {
        showMessage(context, 'Members not updated. ${describeError(error)}');
      }
    }
  }
  if (!context.mounted) return;

  await Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (context) =>
          ReaderScreen(list: list, initialIndex: index, host: host),
    ),
  );
}

class ReaderScreen extends StatefulWidget {
  const ReaderScreen({
    super.key,
    required this.list,
    required this.initialIndex,
    this.host,
  });

  /// Previous and Next move through this list.
  final List<Aarti> list;
  final int initialIndex;

  /// Set when this phone controls a group.
  final HostSession? host;

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  late int _index = widget.initialIndex;
  bool _busy = false;

  Future<void> _goTo(int next) async {
    if (_busy) return;
    final host = widget.host;

    if (host != null) {
      setState(() => _busy = true);
      try {
        await host.show(widget.list[next].id);
      } catch (error) {
        if (!mounted) return;
        setState(() => _busy = false);
        showMessage(context, 'Could not share it: ${describeError(error)}');
        return;
      }
    }

    if (!mounted) return;
    setState(() {
      _index = next;
      _busy = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final aarti = widget.list[_index];
    final colors = Theme.of(context).colorScheme;

    return KeepScreenOn(
      child: Scaffold(
        appBar: AppBar(
          title: Text('${_index + 1} of ${widget.list.length}'),
          actions: [const TextSizeButtons(), FavoriteButton(aarti.id)],
        ),
        body: Column(
          children: [
            if (widget.host != null)
              Container(
                width: double.infinity,
                color: colors.secondaryContainer,
                padding: const EdgeInsets.all(10),
                child: Text(
                  'You are the host: everyone sees this Aarti',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors.onSecondaryContainer),
                ),
              ),
            Expanded(child: LyricsView(aarti)),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _index > 0 && !_busy
                            ? () => _goTo(_index - 1)
                            : null,
                        icon: const Icon(Icons.arrow_back),
                        label: const Text('Previous'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _index < widget.list.length - 1 && !_busy
                            ? () => _goTo(_index + 1)
                            : null,
                        icon: const Icon(Icons.arrow_forward),
                        label: const Text('Next'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
