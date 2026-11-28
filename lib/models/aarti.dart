class Aarti {
  final String id;
  final String name;
  final String category;
  final String lyrics;

  const Aarti({
    required this.id,
    required this.name,
    required this.category,
    required this.lyrics,
  });
}

class AartiCategory {
  final String name;
  final String emoji;

  const AartiCategory({
    required this.name,
    required this.emoji,
  });
}