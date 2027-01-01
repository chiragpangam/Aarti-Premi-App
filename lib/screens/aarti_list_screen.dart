import 'package:flutter/material.dart';

import '../models/aarti.dart';
import '../services/app_store.dart';
import '../services/library.dart';
import '../widgets/common.dart';
import 'reader_screen.dart';

/// A list of Aartis: one category, or the favorites.
class AartiListScreen extends StatelessWidget {
  const AartiListScreen({
    super.key,
    required this.title,
    required this.items,
    required this.emptyText,
  });

  final String title;
  final List<Aarti> Function() items;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      // Rebuilds when favorites change, so an unhearted Aarti leaves the list.
      body: ValueListenableBuilder<Set<String>>(
        valueListenable: AppStore.instance.favorites,
        builder: (context, favorites, child) {
          final list = items();
          if (list.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(emptyText, textAlign: TextAlign.center),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: list.length,
            itemBuilder: (context, index) => AartiCard(
              aarti: list[index],
              leading: CircleAvatar(child: Text('${index + 1}')),
              onTap: () => openReader(context, list, index),
            ),
          );
        },
      ),
    );
  }
}

class AartiSearch extends SearchDelegate<void> {
  AartiSearch() : super(searchFieldLabel: 'Search Aartis');

  @override
  List<Widget> buildActions(BuildContext context) => [
    IconButton(
      tooltip: 'Clear',
      icon: const Icon(Icons.clear),
      onPressed: () => query = '',
    ),
  ];

  @override
  Widget buildLeading(BuildContext context) =>
      BackButton(onPressed: () => close(context, null));

  @override
  Widget buildResults(BuildContext context) => _matches();

  @override
  Widget buildSuggestions(BuildContext context) => _matches();

  Widget _matches() {
    final found = searchAartis(query);
    if (found.isEmpty) {
      return Center(child: Text('No Aarti matches "$query".'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: found.length,
      itemBuilder: (context, index) => AartiCard(
        aarti: found[index],
        onTap: () => openReader(context, found, index),
      ),
    );
  }
}
