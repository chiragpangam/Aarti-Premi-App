import '../models/aarti.dart';


// ============================================================
// CATEGORIES
// ============================================================

const List<AartiCategory> categories = [
  AartiCategory(
    name: 'Ganpati',
    emoji: '🐘',
  ),
  AartiCategory(
    name: 'Vitthal',
    emoji: '🪷',
  ),
  AartiCategory(
    name: 'Krishna',
    emoji: '🦚',
  ),
  AartiCategory(
    name: 'Shiva',
    emoji: '🔱',
  ),
  AartiCategory(
    name: 'Devi',
    emoji: '🌺',
  ),
  AartiCategory(
    name: 'Hanuman',
    emoji: '🙏',
  ),
  AartiCategory(
    name: 'Dattatreya',
    emoji: '🕉️',
  ),
];

// ============================================================
// AARTI DATA
// ============================================================

const List<Aarti> aartis = [
  Aarti(
    id: 'ganpati_aarti',
    name: 'Ganpati Aarti',
    category: 'Ganpati',
    lyrics: '''
Sukhkarta Dukhharta
Varta Vighnachi

Nurvi Purvi Prem Krupa
Jayaachi

Sarvangi Sundar
Uti Shendurachi

Kanthi Jhalke Maal
Mukta Phalanchi

Jai Dev Jai Dev
Jai Mangal Murti

Darshan Maatre Man
Kaamna Purti
''',
  ),

  Aarti(
    id: 'sukhkarta_dukhharta',
    name: 'Sukhkarta Dukhharta',
    category: 'Ganpati',
    lyrics: '''
Sukhkarta Dukhharta
Varta Vighnachi

Nurvi Purvi Prem Krupa
Jayaachi

Sarvangi Sundar
Uti Shendurachi

Kanthi Jhalke Maal
Mukta Phalanchi
''',
  ),

  Aarti(
    id: 'jai_dev_jai_dev',
    name: 'Jai Dev Jai Dev',
    category: 'Ganpati',
    lyrics: '''
Jai Dev Jai Dev
Jai Mangal Murti

Darshan Maatre Man
Kaamna Purti

Jai Dev Jai Dev
Jai Mangal Murti
''',
  ),

  Aarti(
    id: 'durge_durgat_bhari',
    name: 'Durge Durgat Bhari',
    category: 'Devi',
    lyrics: '''
Durge Durgat Bhari
Tujvin Sansari

Anath Nathe Ambe
Karuna Vistari

Vari Vari Janma Maranate
Vari

Hari Padalo Ata
Sankat Nivari
''',
  ),
];
