import '../data/aarti_data.dart';
import '../models/aarti.dart';
import '../models/aarti_sequence.dart';

/// Lookups over the Aartis listed in data/aarti_data.dart.
Aarti? aartiById(String? id) {
  for (final aarti in aartis) {
    if (aarti.id == id) return aarti;
  }
  return null;
}

/// The Aartis of [sequence], in its order. Unknown ids are skipped.
List<Aarti> aartisOfSequence(AartiSequence sequence) =>
    sequence.aartiIds.map(aartiById).nonNulls.toList();

List<Aarti> aartisIn(String category) =>
    aartis.where((aarti) => aarti.category == category).toList();

List<Aarti> searchAartis(String query) {
  final words = query.trim().toLowerCase();
  return aartis
      .where(
        (aarti) =>
            aarti.name.toLowerCase().contains(words) ||
            aarti.category.toLowerCase().contains(words) ||
            aarti.lyrics.toLowerCase().contains(words),
      )
      .toList();
}
