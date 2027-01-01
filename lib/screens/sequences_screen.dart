import 'package:flutter/material.dart';

import '../data/aarti_data.dart';
import '../models/aarti_sequence.dart';
import '../services/app_store.dart';
import '../services/library.dart';
import '../widgets/common.dart';

class SequencesScreen extends StatefulWidget {
  const SequencesScreen({super.key});

  @override
  State<SequencesScreen> createState() => _SequencesScreenState();
}

class _SequencesScreenState extends State<SequencesScreen> {
  final List<AartiSequence> _sequences = AppStore.instance.loadSequences();

  /// Creates a new sequence, or edits the one at [index].
  Future<void> _edit([int? index]) async {
    final result = await Navigator.push<AartiSequence>(
      context,
      MaterialPageRoute<AartiSequence>(
        builder: (context) => SequenceEditor(
          original: index == null ? null : _sequences[index],
          takenNames: {
            for (var i = 0; i < _sequences.length; i++)
              if (i != index) _sequences[i].name,
          },
        ),
      ),
    );
    if (result == null || !mounted) return;

    setState(() {
      if (index == null) {
        _sequences.add(result);
      } else {
        _sequences[index] = result;
      }
    });
    await AppStore.instance.saveSequences(_sequences);
  }

  Future<void> _delete(int index) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete sequence?'),
        content: Text("'${_sequences[index].name}' will be removed."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _sequences.removeAt(index));
    await AppStore.instance.saveSequences(_sequences);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Aarti Sequences')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _edit,
        icon: const Icon(Icons.add),
        label: const Text('Create'),
      ),
      body: _sequences.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'No sequences yet.\nTap Create to set the order your group sings, for example "Wadi Aarti".',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
              itemCount: _sequences.length,
              itemBuilder: (context, index) {
                final sequence = _sequences[index];
                return Card(
                  child: ListTile(
                    title: Text(
                      sequence.name,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text('${sequence.aartiIds.length} Aartis'),
                    onTap: () => _edit(index),
                    trailing: IconButton(
                      tooltip: 'Delete',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _delete(index),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

/// Create or edit one sequence.
class SequenceEditor extends StatefulWidget {
  const SequenceEditor({super.key, this.original, required this.takenNames});

  final AartiSequence? original;
  final Set<String> takenNames;

  @override
  State<SequenceEditor> createState() => _SequenceEditorState();
}

class _SequenceEditorState extends State<SequenceEditor> {
  late final _name = TextEditingController(text: widget.original?.name);
  late final List<String> _ids = [...?widget.original?.aartiIds];

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final available = aartis.where((aarti) => !_ids.contains(aarti.id));
    if (available.isEmpty) {
      showMessage(context, 'Every Aarti is already in this sequence.');
      return;
    }

    final id = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final aarti in available)
              ListTile(
                leading: const Icon(Icons.music_note),
                title: Text(aarti.name),
                subtitle: Text(aarti.category),
                onTap: () => Navigator.pop(context, aarti.id),
              ),
          ],
        ),
      ),
    );
    if (id != null && mounted) setState(() => _ids.add(id));
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      showMessage(context, 'Enter a sequence name.');
    } else if (widget.takenNames.contains(name)) {
      showMessage(context, 'You already have a sequence with this name.');
    } else if (_ids.isEmpty) {
      showMessage(context, 'Add at least one Aarti.');
    } else {
      Navigator.pop(
        context,
        AartiSequence(name: name, aartiIds: List<String>.of(_ids)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.original == null ? 'New sequence' : 'Edit sequence'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _name,
              decoration: const InputDecoration(
                labelText: 'Sequence name',
                hintText: 'Wadi Aarti',
                border: OutlineInputBorder(),
              ),
            ),
          ),
          Expanded(
            child: _ids.isEmpty
                ? const Center(child: Text('Add the Aartis in singing order.'))
                : ReorderableListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    buildDefaultDragHandles: false,
                    itemCount: _ids.length,
                    onReorderItem: (oldIndex, newIndex) => setState(
                      () => _ids.insert(newIndex, _ids.removeAt(oldIndex)),
                    ),
                    itemBuilder: (context, index) {
                      final aarti = aartiById(_ids[index]);
                      return Card(
                        key: ValueKey(_ids[index]),
                        child: ListTile(
                          leading: CircleAvatar(child: Text('${index + 1}')),
                          title: Text(aarti?.name ?? 'Unknown Aarti'),
                          subtitle: Text(aarti?.category ?? ''),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Remove',
                                icon: const Icon(Icons.close),
                                onPressed: () =>
                                    setState(() => _ids.removeAt(index)),
                              ),
                              ReorderableDragStartListener(
                                index: index,
                                child: const Icon(Icons.drag_handle),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _add,
                      icon: const Icon(Icons.add),
                      label: const Text('Add Aarti'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _save,
                      icon: const Icon(Icons.check),
                      label: const Text('Save'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
