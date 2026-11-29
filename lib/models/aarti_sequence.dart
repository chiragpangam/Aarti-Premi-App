class AartiSequence {
  final String name;
  final List<String> aartiIds;

  const AartiSequence({
    required this.name,
    required this.aartiIds,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'aartiIds': aartiIds,
    };
  }

  factory AartiSequence.fromJson(Map<String, dynamic> json) {
    return AartiSequence(
      name: json['name'] ?? '',
      aartiIds: List<String>.from(json['aartiIds'] ?? []),
    );
  }
}