import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// ============================================================
// SUPABASE CONFIGURATION
// ============================================================

const String supabaseProjectUrl =
    'https://nfkqjldzkrzsmsozrmte.supabase.co';

const String supabasePublishableKey =
    'sb_publishable_O6TfsQVpv3F0slvVBZ-OxQ_uFbz_Io7';

// ============================================================
// LOCAL STORAGE KEYS
// ============================================================

const String favoriteAartisKey = 'favoriteAartis';
const String aartiSequencesKey = 'aartiSequences';

const String activeRoomCodeKey = 'activeRoomCode';
const String activeHostIdKey = 'activeHostId';

// ============================================================
// MAIN
// ============================================================

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: supabaseProjectUrl,
    publishableKey: supabasePublishableKey,
  );

  runApp(const AartiApp());
}

// ============================================================
// SUPABASE CLIENT
// ============================================================

final supabase = Supabase.instance.client;

// ============================================================
// APP
// ============================================================

class AartiApp extends StatelessWidget {
  const AartiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Aarti App',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.orange,
        ),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

// ============================================================
// AARTI MODEL
// ============================================================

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

// ============================================================
// CATEGORY MODEL
// ============================================================

class AartiCategory {
  final String name;
  final String emoji;

  const AartiCategory({
    required this.name,
    required this.emoji,
  });
}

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

// ============================================================
// AARTI SEQUENCE MODEL
// ============================================================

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

  factory AartiSequence.fromJson(
      Map<String, dynamic> json,
      ) {
    return AartiSequence(
      name: json['name'] ?? '',
      aartiIds: List<String>.from(
        json['aartiIds'] ?? [],
      ),
    );
  }
}

// ============================================================
// ROOM SYNC HELPER
// ============================================================
//
// This is the important new function.
//
// It updates Supabase ONLY when we have:
// 1. room code
// 2. host ID
//
// Therefore normal individual browsing is unaffected.
//
// ============================================================

Future<void> syncAartiToRoom({
  required String roomCode,
  required String hostId,
  required String aartiId,
}) async {
  final result = await supabase
      .from('rooms')
      .update({
    'current_aarti_id': aartiId,
  })
      .eq(
    'room_code',
    roomCode,
  )
      .eq(
    'host_id',
    hostId,
  )
      .eq(
    'is_active',
    true,
  )
      .select('id')
      .maybeSingle();

  if (result == null) {
    throw Exception(
      'Active room was not found.',
    );
  }
}

// ============================================================
// HOME PAGE
// ============================================================

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Set<String> favoriteAartis = {};

  List<AartiSequence> sequences = [];

  String? activeRoomCode;
  String? activeHostId;

  bool isLoadingRoom = true;

  @override
  void initState() {
    super.initState();

    loadFavorites();
    loadSequences();
    loadActiveRoom();
  }

  // ==========================================================
  // FAVORITES
  // ==========================================================

  Future<void> loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();

    final saved =
        prefs.getStringList(favoriteAartisKey) ?? [];

    if (!mounted) return;

    setState(() {
      favoriteAartis = saved.toSet();
    });
  }

  Future<void> saveFavorites() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setStringList(
      favoriteAartisKey,
      favoriteAartis.toList(),
    );
  }

  Future<void> toggleFavorite(String id) async {
    setState(() {
      if (favoriteAartis.contains(id)) {
        favoriteAartis.remove(id);
      } else {
        favoriteAartis.add(id);
      }
    });

    await saveFavorites();
  }

  // ==========================================================
  // SEQUENCES
  // ==========================================================

  Future<void> loadSequences() async {
    final prefs = await SharedPreferences.getInstance();

    final saved =
        prefs.getStringList(aartiSequencesKey) ?? [];

    final loaded = <AartiSequence>[];

    for (final item in saved) {
      try {
        loaded.add(
          AartiSequence.fromJson(
            jsonDecode(item),
          ),
        );
      } catch (_) {}
    }

    if (!mounted) return;

    setState(() {
      sequences = loaded;
    });
  }

  Future<void> saveSequences() async {
    final prefs = await SharedPreferences.getInstance();

    final data = sequences
        .map(
          (sequence) => jsonEncode(
        sequence.toJson(),
      ),
    )
        .toList();

    await prefs.setStringList(
      aartiSequencesKey,
      data,
    );
  }

  // ==========================================================
  // LOAD ACTIVE ROOM
  // ==========================================================

  Future<void> loadActiveRoom() async {
    final prefs =
    await SharedPreferences.getInstance();

    final savedRoomCode =
    prefs.getString(activeRoomCodeKey);

    final savedHostId =
    prefs.getString(activeHostIdKey);

    if (savedRoomCode == null ||
        savedHostId == null) {
      if (!mounted) return;

      setState(() {
        activeRoomCode = null;
        activeHostId = null;
        isLoadingRoom = false;
      });

      return;
    }

    try {
      final room = await supabase
          .from('rooms')
          .select()
          .eq(
        'room_code',
        savedRoomCode,
      )
          .eq(
        'is_active',
        true,
      )
          .maybeSingle();

      if (room == null) {
        await prefs.remove(
          activeRoomCodeKey,
        );

        await prefs.remove(
          activeHostIdKey,
        );

        if (!mounted) return;

        setState(() {
          activeRoomCode = null;
          activeHostId = null;
          isLoadingRoom = false;
        });

        return;
      }

      if (!mounted) return;

      setState(() {
        activeRoomCode = savedRoomCode;
        activeHostId = savedHostId;
        isLoadingRoom = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        isLoadingRoom = false;
      });
    }
  }

  // ==========================================================
  // SYNC AARTI FROM HOME
  // ==========================================================

  Future<bool> syncFromHome(String aartiId) async {
    // No active room = normal individual browsing.
    if (activeRoomCode == null ||
        activeHostId == null) {
      return true;
    }

    try {
      await syncAartiToRoom(
        roomCode: activeRoomCode!,
        hostId: activeHostId!,
        aartiId: aartiId,
      );

      return true;
    } catch (e) {
      if (!mounted) return false;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not sync Aarti: $e',
          ),
        ),
      );

      return false;
    }
  }

  // ==========================================================
  // GET ACTIVE AARTI
  // ==========================================================

  Future<String> getActiveAartiName() async {
    if (activeRoomCode == null) {
      return 'No active Aarti';
    }

    try {
      final room = await supabase
          .from('rooms')
          .select('current_aarti_id')
          .eq(
        'room_code',
        activeRoomCode!,
      )
          .eq(
        'is_active',
        true,
      )
          .maybeSingle();

      if (room == null) {
        return 'Room unavailable';
      }

      final id = room['current_aarti_id'];

      for (final aarti in aartis) {
        if (aarti.id == id) {
          return aarti.name;
        }
      }

      return 'Aarti';
    } catch (_) {
      return 'Group Aarti';
    }
  }

  // ==========================================================
  // OPEN ACTIVE ROOM
  // ==========================================================

  Future<void> openActiveRoom() async {
    if (activeRoomCode == null ||
        activeHostId == null) {
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => HostRoomPage(
          roomCode: activeRoomCode!,
          hostId: activeHostId!,
        ),
      ),
    );

    await loadActiveRoom();
  }

  // ==========================================================
  // GROUP AARTI
  // ==========================================================

  void openGroupAarti() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
        const GroupAartiPage(),
      ),
    ).then((_) {
      loadActiveRoom();
    });
  }

  // ==========================================================
  // SEQUENCES
  // ==========================================================

  Future<void> openSequences() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            SequenceListPage(
              sequences: sequences,
              onSequencesChanged:
                  (updated) async {
                setState(() {
                  sequences = updated;
                });

                await saveSequences();
              },
            ),
      ),
    );

    await loadSequences();
  }

  // ==========================================================
  // CATEGORY
  // ==========================================================

  void openCategory(
      AartiCategory category,
      ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            CategoryPage(
              category: category.name,
              emoji: category.emoji,
              favoriteAartis: favoriteAartis,
              onFavoriteChanged:
              toggleFavorite,
              activeRoomCode:
              activeRoomCode,
              activeHostId:
              activeHostId,
            ),
      ),
    ).then((_) {
      loadFavorites();
    });
  }

  // ==========================================================
  // OPEN AARTI FROM HOME
  // ==========================================================

  Future<void> openAartiFromHome(
      int index,
      ) async {
    final aarti = aartis[index];

    final synced =
    await syncFromHome(aarti.id);

    if (!synced) return;

    if (!mounted) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            AartiReader(
              aartis: aartis,
              currentIndex: index,
              favoriteAartis:
              favoriteAartis,
              onFavoriteChanged:
              toggleFavorite,
              activeRoomCode:
              activeRoomCode,
              activeHostId:
              activeHostId,
            ),
      ),
    );

    await loadFavorites();
    await loadActiveRoom();
  }

  // ==========================================================
  // GROUP AARTI CARD
  // ==========================================================

  Widget buildGroupAartiCard() {
    if (activeRoomCode == null) {
      return Card(
        child: ListTile(
          leading: const CircleAvatar(
            child: Icon(Icons.groups),
          ),
          title: const Text(
            'Group Aarti',
            style: TextStyle(
              fontSize: 17,
              fontWeight:
              FontWeight.bold,
            ),
          ),
          subtitle: const Text(
            'Create or join a shared Aarti room',
          ),
          trailing: const Icon(
            Icons.arrow_forward_ios,
            size: 18,
          ),
          onTap: openGroupAarti,
        ),
      );
    }

    return Card(
      elevation: 3,
      child: ListTile(
        leading: const CircleAvatar(
          child: Icon(Icons.groups),
        ),
        title: const Text(
          'Active Group Aarti',
          style: TextStyle(
            fontSize: 17,
            fontWeight:
            FontWeight.bold,
          ),
        ),
        subtitle:
        FutureBuilder<String>(
          future: getActiveAartiName(),
          builder:
              (context, snapshot) {
            return Text(
              'Room: $activeRoomCode\n'
                  'Host • ${snapshot.data ?? "Loading..."}',
            );
          },
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          size: 18,
        ),
        onTap: openActiveRoom,
      ),
    );
  }

  // ==========================================================
  // HOME UI
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '🕉️ Aarti App',
          style: TextStyle(
            fontWeight:
            FontWeight.bold,
          ),
        ),
      ),
      body: isLoadingRoom
          ? const Center(
        child:
        CircularProgressIndicator(),
      )
          : ListView(
        padding:
        const EdgeInsets.all(16),
        children: [
          const Text(
            'Aartis',
            style: TextStyle(
              fontSize: 28,
              fontWeight:
              FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Choose an Aarti category',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey,
            ),
          ),

          const SizedBox(height: 20),

          buildGroupAartiCard(),

          const SizedBox(height: 12),

          // ==================================================
          // SEQUENCES
          // ==================================================

          Card(
            child: ListTile(
              leading:
              const CircleAvatar(
                child: Icon(
                  Icons.playlist_play,
                ),
              ),
              title: const Text(
                'My Aarti Sequences',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight:
                  FontWeight.bold,
                ),
              ),
              subtitle: const Text(
                'Create and manage your Aarti order',
              ),
              trailing:
              const Icon(
                Icons.arrow_forward_ios,
                size: 18,
              ),
              onTap:
              openSequences,
            ),
          ),

          const SizedBox(height: 24),

          // ==================================================
          // CATEGORIES
          // ==================================================

          const Text(
            'Categories',
            style: TextStyle(
              fontSize: 21,
              fontWeight:
              FontWeight.bold,
            ),
          ),

          const SizedBox(height: 12),

          GridView.builder(
            shrinkWrap: true,
            physics:
            const NeverScrollableScrollPhysics(),
            itemCount:
            categories.length,
            gridDelegate:
            const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio:
              1.15,
            ),
            itemBuilder:
                (context, index) {
              final category =
              categories[index];

              final count =
                  aartis
                      .where(
                        (aarti) =>
                    aarti.category ==
                        category.name,
                  )
                      .length;

              return Card(
                child: InkWell(
                  borderRadius:
                  BorderRadius
                      .circular(12),
                  onTap: () {
                    openCategory(
                      category,
                    );
                  },
                  child: Column(
                    mainAxisAlignment:
                    MainAxisAlignment
                        .center,
                    children: [
                      Text(
                        category.emoji,
                        style:
                        const TextStyle(
                          fontSize: 30,
                        ),
                      ),

                      const SizedBox(
                        height: 6,
                      ),

                      Text(
                        category.name,
                        style:
                        const TextStyle(
                          fontSize: 17,
                          fontWeight:
                          FontWeight
                              .bold,
                        ),
                      ),

                      const SizedBox(
                        height: 4,
                      ),

                      Text(
                        '$count Aartis',
                        style:
                        const TextStyle(
                          color:
                          Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 24),

          // ==================================================
          // ALL AARTIS
          // ==================================================

          const Text(
            'All Aartis',
            style: TextStyle(
              fontSize: 21,
              fontWeight:
              FontWeight.bold,
            ),
          ),

          const SizedBox(height: 12),

          for (int i = 0;
          i < aartis.length;
          i++)
            Card(
              margin:
              const EdgeInsets.only(
                bottom: 12,
              ),
              child: ListTile(
                leading:
                const CircleAvatar(
                  child: Icon(
                    Icons.music_note,
                  ),
                ),
                title: Text(
                  aartis[i].name,
                  style:
                  const TextStyle(
                    fontWeight:
                    FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  aartis[i].category,
                ),
                trailing: IconButton(
                  tooltip: favoriteAartis.contains(aartis[i].id)
                      ? 'Remove from Favorites'
                      : 'Add to Favorites',
                  onPressed: () {
                    toggleFavorite(aartis[i].id);
                  },
                  icon: Icon(
                    favoriteAartis.contains(aartis[i].id)
                        ? Icons.favorite
                        : Icons.favorite_border,
                    color: favoriteAartis.contains(aartis[i].id)
                        ? Colors.red
                        : Colors.grey,
                  ),
                ),

                // ==================================================
                // FIX:
                // HOME AARTI NOW SYNCS TO ROOM
                // ==================================================

                onTap: () {
                  openAartiFromHome(i);
                },
              ),
            ),
        ],
      ),
    );
  }
}

// ============================================================
// CATEGORY PAGE
// ============================================================

class CategoryPage extends StatelessWidget {
  final String category;
  final String emoji;

  final Set<String> favoriteAartis;

  final Future<void> Function(
      String id,
      ) onFavoriteChanged;

  // NEW
  final String? activeRoomCode;
  final String? activeHostId;

  const CategoryPage({
    super.key,
    required this.category,
    required this.emoji,
    required this.favoriteAartis,
    required this.onFavoriteChanged,
    this.activeRoomCode,
    this.activeHostId,
  });

  Future<void> openAarti(
      BuildContext context,
      Aarti aarti,
      List<Aarti> categoryAartis,
      int index,
      ) async {
    // If this device is hosting an active room,
    // synchronize before opening the reader.
    if (activeRoomCode != null &&
        activeHostId != null) {
      try {
        await syncAartiToRoom(
          roomCode: activeRoomCode!,
          hostId: activeHostId!,
          aartiId: aarti.id,
        );
      } catch (e) {
        if (!context.mounted) return;

        ScaffoldMessenger.of(context)
            .showSnackBar(
          SnackBar(
            content: Text(
              'Could not sync Aarti: $e',
            ),
          ),
        );

        return;
      }
    }

    if (!context.mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            AartiReader(
              aartis: categoryAartis,
              currentIndex: index,
              favoriteAartis:
              favoriteAartis,
              onFavoriteChanged:
              onFavoriteChanged,
              activeRoomCode:
              activeRoomCode,
              activeHostId:
              activeHostId,
            ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categoryAartis = aartis
        .where(
          (aarti) =>
      aarti.category == category,
    )
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '$emoji $category Aartis',
        ),
      ),
      body: categoryAartis.isEmpty
          ? Center(
        child: Text(
          'No $category Aartis added yet.',
        ),
      )
          : ListView.builder(
        padding:
        const EdgeInsets.all(12),
        itemCount:
        categoryAartis.length,
        itemBuilder:
            (context, index) {
          final aarti =
          categoryAartis[index];



          return Card(
            margin:
            const EdgeInsets.only(
              bottom: 10,
            ),
            child: ListTile(
              leading: CircleAvatar(
                child: Text(
                  '${index + 1}',
                ),
              ),
              title: Text(
                aarti.name,
                style:
                const TextStyle(
                  fontWeight:
                  FontWeight.bold,
                ),
              ),
              subtitle:
              Text(aarti.category),
              trailing: StatefulBuilder(
                builder: (context, setHeartState) {
                  final isFav =
                  favoriteAartis.contains(aarti.id);

                  return IconButton(
                    tooltip: isFav
                        ? 'Remove from Favorites'
                        : 'Add to Favorites',
                    icon: Icon(
                      isFav
                          ? Icons.favorite
                          : Icons.favorite_border,
                      color: isFav ? Colors.red : null,
                    ),
                    onPressed: () async {
                      await onFavoriteChanged(aarti.id);
                      setHeartState(() {});
                    },
                  );
                },
              ),
              onTap: () {
                openAarti(
                  context,
                  aarti,
                  categoryAartis,
                  index,
                );
              },
            ),
          );
        },
      ),
    );
  }
}

// ============================================================
// AARTI READER
// ============================================================

class AartiReader extends StatefulWidget {
  final List<Aarti> aartis;
  final int currentIndex;

  final Set<String> favoriteAartis;

  final Future<void> Function(
      String id,
      ) onFavoriteChanged;

  // NEW:
  // These are only supplied when the host is
  // reading an Aarti inside an active room.
  final String? activeRoomCode;
  final String? activeHostId;

  const AartiReader({
    super.key,
    required this.aartis,
    required this.currentIndex,
    required this.favoriteAartis,
    required this.onFavoriteChanged,
    this.activeRoomCode,
    this.activeHostId,
  });

  @override
  State<AartiReader> createState() =>
      _AartiReaderState();
}

class _AartiReaderState
    extends State<AartiReader> {
  late int currentIndex;

  bool isSyncing = false;

  @override
  void initState() {
    super.initState();

    currentIndex =
        widget.currentIndex;
  }

  // ==========================================================
  // SYNC CURRENT AARTI
  // ==========================================================

  Future<bool> syncCurrentAarti() async {
    if (widget.activeRoomCode == null ||
        widget.activeHostId == null) {
      return true;
    }

    try {
      setState(() {
        isSyncing = true;
      });

      await syncAartiToRoom(
        roomCode:
        widget.activeRoomCode!,
        hostId:
        widget.activeHostId!,
        aartiId:
        widget.aartis[currentIndex].id,
      );

      return true;
    } catch (e) {
      if (!mounted) return false;

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            'Could not sync Aarti: $e',
          ),
        ),
      );

      return false;
    } finally {
      if (mounted) {
        setState(() {
          isSyncing = false;
        });
      }
    }
  }

  // ==========================================================
  // PREVIOUS
  // ==========================================================

  Future<void> previous() async {
    if (currentIndex <= 0 ||
        isSyncing) {
      return;
    }

    final oldIndex = currentIndex;

    setState(() {
      currentIndex--;
    });

    final success =
    await syncCurrentAarti();

    if (!success && mounted) {
      setState(() {
        currentIndex = oldIndex;
      });
    }
  }

  // ==========================================================
  // NEXT
  // ==========================================================

  Future<void> next() async {
    if (currentIndex >=
        widget.aartis.length - 1 ||
        isSyncing) {
      return;
    }

    final oldIndex = currentIndex;

    setState(() {
      currentIndex++;
    });

    final success =
    await syncCurrentAarti();

    if (!success && mounted) {
      setState(() {
        currentIndex = oldIndex;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final aarti =
    widget.aartis[currentIndex];

    final isFavorite =
    widget.favoriteAartis
        .contains(aarti.id);

    return Scaffold(
      appBar: AppBar(
        title: Text(aarti.name),
      ),
      body: Column(
        children: [
          Expanded(
            child:
            SingleChildScrollView(
              padding:
              const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment
                    .start,
                children: [
                  Text(
                    '🙏 ${aarti.name}',
                    style:
                    const TextStyle(
                      fontSize: 26,
                      fontWeight:
                      FontWeight.bold,
                    ),
                  ),

                  const SizedBox(
                    height: 8,
                  ),

                  Text(
                    'Category: ${aarti.category}',
                    style:
                    const TextStyle(
                      color: Colors.grey,
                    ),
                  ),

                  // ==================================================
                  // HOST SYNC INDICATOR
                  // ==================================================

                  if (widget
                      .activeRoomCode !=
                      null &&
                      widget.activeHostId !=
                          null) ...[
                    const SizedBox(
                      height: 12,
                    ),
                    Container(
                      width:
                      double.infinity,
                      padding:
                      const EdgeInsets
                          .symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration:
                      BoxDecoration(
                        borderRadius:
                        BorderRadius
                            .circular(
                          12,
                        ),
                        color: Colors
                            .orange
                            .withValues(
                          alpha: 0.12,
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.groups,
                            size: 20,
                          ),
                          const SizedBox(
                            width: 8,
                          ),
                          Expanded(
                            child: Text(
                              'Host • Room ${widget.activeRoomCode}',
                              style:
                              const TextStyle(
                                fontWeight:
                                FontWeight
                                    .w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(
                    height: 20,
                  ),

                  Center(
                    child:
                    ElevatedButton.icon(
                      onPressed: () async {
                        await widget
                            .onFavoriteChanged(
                          aarti.id,
                        );

                        if (mounted) {
                          setState(() {});
                        }
                      },
                      icon: Icon(
                        isFavorite
                            ? Icons.favorite
                            : Icons
                            .favorite_border,
                      ),
                      label: Text(
                        isFavorite
                            ? 'Remove Favorite'
                            : 'Add to Favorites',
                      ),
                    ),
                  ),

                  const SizedBox(
                    height: 25,
                  ),

                  Container(
                    width:
                    double.infinity,
                    padding:
                    const EdgeInsets.all(
                      20,
                    ),
                    decoration:
                    BoxDecoration(
                      borderRadius:
                      BorderRadius.circular(
                        16,
                      ),
                      color: Theme.of(
                        context,
                      )
                          .colorScheme
                          .surfaceContainerHighest,
                    ),
                    child: Text(
                      aarti.lyrics,
                      style:
                      const TextStyle(
                        fontSize: 20,
                        height: 1.7,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          SafeArea(
            child: Padding(
              padding:
              const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child:
                    OutlinedButton.icon(
                      onPressed:
                      currentIndex > 0 &&
                          !isSyncing
                          ? previous
                          : null,
                      icon:
                      const Icon(
                        Icons.arrow_back,
                      ),
                      label:
                      const Text(
                        'Previous',
                      ),
                    ),
                  ),

                  const SizedBox(
                    width: 12,
                  ),

                  Expanded(
                    child:
                    ElevatedButton.icon(
                      onPressed:
                      currentIndex <
                          widget
                              .aartis
                              .length -
                              1 &&
                          !isSyncing
                          ? next
                          : null,
                      icon:
                      const Icon(
                        Icons.arrow_forward,
                      ),
                      label:
                      const Text(
                        'Next',
                      ),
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

// ============================================================
// GROUP AARTI PAGE
// ============================================================

class GroupAartiPage
    extends StatelessWidget {
  const GroupAartiPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title:
        const Text('Group Aarti'),
      ),
      body: Padding(
        padding:
        const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment:
          MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.groups,
              size: 80,
              color: Colors.orange,
            ),

            const SizedBox(
              height: 20,
            ),

            const Text(
              'Group Aarti',
              style:
              TextStyle(
                fontSize: 28,
                fontWeight:
                FontWeight.bold,
              ),
            ),

            const SizedBox(
              height: 10,
            ),

            const Text(
              'Create a room and share the same Aarti with everyone.',
              textAlign:
              TextAlign.center,
              style:
              TextStyle(
                color: Colors.grey,
                fontSize: 16,
              ),
            ),

            const SizedBox(
              height: 40,
            ),

            SizedBox(
              width:
              double.infinity,
              height: 55,
              child:
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder:
                          (context) =>
                      const CreateRoomPage(),
                    ),
                  );
                },
                icon:
                const Icon(Icons.add),
                label:
                const Text(
                  'Create Room',
                  style:
                  TextStyle(
                    fontSize: 18,
                  ),
                ),
              ),
            ),

            const SizedBox(
              height: 15,
            ),

            SizedBox(
              width:
              double.infinity,
              height: 55,
              child:
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder:
                          (context) =>
                      const JoinRoomPage(),
                    ),
                  );
                },
                icon:
                const Icon(
                  Icons.login,
                ),
                label:
                const Text(
                  'Join Room',
                  style:
                  TextStyle(
                    fontSize: 18,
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

// ============================================================
// CREATE ROOM PAGE
// ============================================================

class CreateRoomPage
    extends StatefulWidget {
  const CreateRoomPage({
    super.key,
  });

  @override
  State<CreateRoomPage> createState() =>
      _CreateRoomPageState();
}

class _CreateRoomPageState
    extends State<CreateRoomPage> {
  bool isCreating = false;

  String generateRoomCode() {
    const characters = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random.secure();

    return List.generate(
      5,
          (_) => characters[random.nextInt(characters.length)],
    ).join();
  }

  Future<void> createRoom() async {
    setState(() {
      isCreating = true;
    });

    try {
      final hostId =
      DateTime.now().millisecondsSinceEpoch.toString();

      String roomCode = '';

      for (var attempt = 0; attempt < 5; attempt++) {
        roomCode = generateRoomCode();

        try {
          await supabase.from('rooms').insert({
            'room_code': roomCode,
            'host_id': hostId,
            'current_aarti_id': 'ganpati_aarti',
            'is_active': true,
          });
          break;
        } on PostgrestException catch (e) {
          // 23505 = duplicate code, so try a new one.
          if (e.code != '23505' || attempt == 4) rethrow;
        }
      }

      // ======================================================
      // SAVE LOCALLY
      // ======================================================

      final prefs =
      await SharedPreferences
          .getInstance();

      await prefs.setString(
        activeRoomCodeKey,
        roomCode,
      );

      await prefs.setString(
        activeHostIdKey,
        hostId,
      );

      if (!mounted) return;

      // ======================================================
      // SHOW CODE
      // ======================================================

      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) {
          return AlertDialog(
            title:
            const Text(
              'Group Aarti Created',
            ),
            content: Column(
              mainAxisSize:
              MainAxisSize.min,
              children: [
                const Text(
                  'Share this Room Code with the members:',
                  textAlign:
                  TextAlign.center,
                ),

                const SizedBox(
                  height: 20,
                ),

                Text(
                  roomCode,
                  style:
                  const TextStyle(
                    fontSize: 32,
                    fontWeight:
                    FontWeight.bold,
                    letterSpacing: 5,
                  ),
                ),

                const SizedBox(
                  height: 10,
                ),

                OutlinedButton.icon(
                  onPressed: () {
                    Clipboard.setData(
                      ClipboardData(
                        text: roomCode,
                      ),
                    );

                    ScaffoldMessenger
                        .of(
                      context,
                    ).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Room code copied',
                        ),
                      ),
                    );
                  },
                  icon:
                  const Icon(
                    Icons.copy,
                  ),
                  label:
                  const Text(
                    'Copy Code',
                  ),
                ),
              ],
            ),
            actions: [
              FilledButton(
                onPressed: () {
                  Navigator.pop(
                    context,
                  );
                },
                child:
                const Text(
                  'Go to Home',
                ),
              ),
            ],
          );
        },
      );

      if (!mounted) return;

      // ======================================================
      // RETURN HOME
      // ======================================================

      Navigator.popUntil(
        context,
            (route) => route.isFirst,
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(
        SnackBar(
          content: Text(
            'Could not create room: $e',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isCreating = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title:
        const Text('Create Room'),
      ),
      body: Center(
        child: Padding(
          padding:
          const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment:
            MainAxisAlignment.center,
            children: [
              const Icon(
                Icons
                    .add_circle_outline,
                size: 80,
                color: Colors.orange,
              ),

              const SizedBox(
                height: 25,
              ),

              const Text(
                'Create a Group Aarti Room',
                textAlign:
                TextAlign.center,
                style:
                TextStyle(
                  fontSize: 24,
                  fontWeight:
                  FontWeight.bold,
                ),
              ),

              const SizedBox(
                height: 12,
              ),

              const Text(
                'You will become the Host and control which Aarti everyone sees.',
                textAlign:
                TextAlign.center,
                style:
                TextStyle(
                  color: Colors.grey,
                  fontSize: 16,
                ),
              ),

              const SizedBox(
                height: 35,
              ),

              SizedBox(
                width:
                double.infinity,
                height: 55,
                child:
                ElevatedButton.icon(
                  onPressed:
                  isCreating
                      ? null
                      : createRoom,
                  icon: isCreating
                      ? const SizedBox(
                    height: 20,
                    width: 20,
                    child:
                    CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                      : const Icon(
                    Icons.add,
                  ),
                  label: Text(
                    isCreating
                        ? 'Creating...'
                        : 'Create Room',
                    style:
                    const TextStyle(
                      fontSize: 18,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// HOST ROOM PAGE
// ============================================================

class HostRoomPage
    extends StatefulWidget {
  final String roomCode;
  final String hostId;

  const HostRoomPage({
    super.key,
    required this.roomCode,
    required this.hostId,
  });

  @override
  State<HostRoomPage> createState() =>
      _HostRoomPageState();
}

class _HostRoomPageState
    extends State<HostRoomPage> {
  String? currentAartiId;

  bool isLoading = true;
  bool isChangingAarti = false;
  bool isDismissing = false;

  @override
  void initState() {
    super.initState();

    loadRoom();
  }

  // ==========================================================
  // LOAD ROOM
  // ==========================================================

  Future<void> loadRoom() async {
    try {
      final room = await supabase
          .from('rooms')
          .select()
          .eq(
        'room_code',
        widget.roomCode,
      )
          .eq(
        'is_active',
        true,
      )
          .maybeSingle();

      if (room == null) {
        final prefs =
        await SharedPreferences
            .getInstance();

        await prefs.remove(
          activeRoomCodeKey,
        );

        await prefs.remove(
          activeHostIdKey,
        );

        if (!mounted) return;

        ScaffoldMessenger.of(
          context,
        ).showSnackBar(
          const SnackBar(
            content: Text(
              'This group is no longer active',
            ),
          ),
        );

        Navigator.pop(context);
        return;
      }

      if (!mounted) return;

      setState(() {
        currentAartiId =
        room['current_aarti_id'];

        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(
        SnackBar(
          content: Text(
            'Could not load room: $e',
          ),
        ),
      );
    }
  }

  // ==========================================================
  // CHANGE AARTI
  // ==========================================================

  Future<void> changeAarti(
      int newIndex,
      ) async {
    if (isChangingAarti) {
      return;
    }

    setState(() {
      isChangingAarti = true;
    });

    try {
      final newAarti =
      aartis[newIndex];

      await syncAartiToRoom(
        roomCode: widget.roomCode,
        hostId: widget.hostId,
        aartiId: newAarti.id,
      );

      if (!mounted) return;

      setState(() {
        currentAartiId =
            newAarti.id;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(
        SnackBar(
          content: Text(
            'Could not change Aarti: $e',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isChangingAarti = false;
        });
      }
    }
  }

  // ==========================================================
  // OPEN CURRENT AARTI
  // ==========================================================

  void openCurrentAarti() {
    if (currentAartiId == null) {
      return;
    }

    final index =
    aartis.indexWhere(
          (aarti) =>
      aarti.id ==
          currentAartiId,
    );

    if (index == -1) {
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            AartiReader(
              aartis: aartis,
              currentIndex: index,
              favoriteAartis: {},
              onFavoriteChanged:
                  (_) async {},
              activeRoomCode:
              widget.roomCode,
              activeHostId:
              widget.hostId,
            ),
      ),
    );
  }

  // ==========================================================
  // DISMISS GROUP
  // ==========================================================

  Future<void> dismissGroup() async {
    final shouldDismiss =
    await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title:
          const Text(
            'Dismiss Group?',
          ),
          content:
          const Text(
            'This will end the current Group Aarti room. '
                'Members will no longer be able to use this room.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  context,
                  false,
                );
              },
              child:
              const Text(
                'Cancel',
              ),
            ),
            FilledButton(
              style:
              FilledButton.styleFrom(
                backgroundColor:
                Colors.red,
              ),
              onPressed: () {
                Navigator.pop(
                  context,
                  true,
                );
              },
              child:
              const Text(
                'Dismiss Group',
              ),
            ),
          ],
        );
      },
    );

    if (shouldDismiss != true) {
      return;
    }

    setState(() {
      isDismissing = true;
    });

    try {
      // ======================================================
      // SOFT DELETE
      // ======================================================

      await supabase
          .from('rooms')
          .update({
        'is_active': false,
      })
          .eq(
        'room_code',
        widget.roomCode,
      )
          .eq(
        'host_id',
        widget.hostId,
      );

      // ======================================================
      // CLEAR LOCAL ROOM
      // ======================================================

      final prefs =
      await SharedPreferences
          .getInstance();

      await prefs.remove(
        activeRoomCodeKey,
      );

      await prefs.remove(
        activeHostIdKey,
      );

      if (!mounted) return;

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(
        SnackBar(
          content: Text(
            'Could not dismiss group: $e',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isDismissing = false;
        });
      }
    }
  }

  // ==========================================================
  // CURRENT INDEX
  // ==========================================================

  int get currentIndex {
    if (currentAartiId == null) {
      return 0;
    }

    final index =
    aartis.indexWhere(
          (aarti) =>
      aarti.id ==
          currentAartiId,
    );

    return index == -1
        ? 0
        : index;
  }

  // ==========================================================
  // HOST UI
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        appBar: AppBar(
          title:
          const Text('Host Room'),
        ),
        body:
        const Center(
          child:
          CircularProgressIndicator(),
        ),
      );
    }

    final currentAarti =
    aartis[currentIndex];

    return Scaffold(
      appBar: AppBar(
        title:
        const Text('Host Room'),
      ),
      body: ListView(
        padding:
        const EdgeInsets.all(20),
        children: [
          const Icon(
            Icons.groups,
            size: 70,
            color: Colors.orange,
          ),

          const SizedBox(
            height: 15,
          ),

          const Text(
            'Group Aarti Active',
            textAlign:
            TextAlign.center,
            style:
            TextStyle(
              fontSize: 26,
              fontWeight:
              FontWeight.bold,
            ),
          ),

          const SizedBox(
            height: 20,
          ),

          const Text(
            'Room Code',
            textAlign:
            TextAlign.center,
            style:
            TextStyle(
              color: Colors.grey,
              fontSize: 16,
            ),
          ),

          const SizedBox(
            height: 8,
          ),

          Container(
            padding:
            const EdgeInsets
                .symmetric(
              vertical: 16,
              horizontal: 20,
            ),
            decoration:
            BoxDecoration(
              borderRadius:
              BorderRadius.circular(
                15,
              ),
              border:
              Border.all(
                color: Colors.orange,
                width: 2,
              ),
            ),
            child: Row(
              mainAxisAlignment:
              MainAxisAlignment
                  .center,
              children: [
                Text(
                  widget.roomCode,
                  style:
                  const TextStyle(
                    fontSize: 32,
                    fontWeight:
                    FontWeight.bold,
                    letterSpacing: 5,
                  ),
                ),

                const SizedBox(
                  width: 10,
                ),

                IconButton(
                  onPressed: () {
                    Clipboard.setData(
                      ClipboardData(
                        text:
                        widget.roomCode,
                      ),
                    );

                    ScaffoldMessenger
                        .of(
                      context,
                    ).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Room code copied',
                        ),
                      ),
                    );
                  },
                  icon:
                  const Icon(
                    Icons.copy,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(
            height: 30,
          ),

          Card(
            child: Padding(
              padding:
              const EdgeInsets.all(
                18,
              ),
              child: Column(
                children: [
                  const Text(
                    'Current Aarti',
                    style:
                    TextStyle(
                      color:
                      Colors.grey,
                    ),
                  ),

                  const SizedBox(
                    height: 8,
                  ),

                  Text(
                    currentAarti.name,
                    textAlign:
                    TextAlign.center,
                    style:
                    const TextStyle(
                      fontSize: 22,
                      fontWeight:
                      FontWeight.bold,
                    ),
                  ),

                  const SizedBox(
                    height: 15,
                  ),

                  SizedBox(
                    width:
                    double.infinity,
                    child:
                    ElevatedButton
                        .icon(
                      onPressed:
                      openCurrentAarti,
                      icon:
                      const Icon(
                        Icons.menu_book,
                      ),
                      label:
                      const Text(
                        'Open Current Aarti',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(
            height: 20,
          ),

          Row(
            children: [
              Expanded(
                child:
                OutlinedButton
                    .icon(
                  onPressed:
                  currentIndex >
                      0 &&
                      !isChangingAarti
                      ? () {
                    changeAarti(
                      currentIndex -
                          1,
                    );
                  }
                      : null,
                  icon:
                  const Icon(
                    Icons.arrow_back,
                  ),
                  label:
                  const Text(
                    'Previous',
                  ),
                ),
              ),

              const SizedBox(
                width: 12,
              ),

              Expanded(
                child:
                ElevatedButton
                    .icon(
                  onPressed:
                  currentIndex <
                      aartis.length -
                          1 &&
                      !isChangingAarti
                      ? () {
                    changeAarti(
                      currentIndex +
                          1,
                    );
                  }
                      : null,
                  icon:
                  const Icon(
                    Icons.arrow_forward,
                  ),
                  label:
                  const Text(
                    'Next',
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(
            height: 30,
          ),

          const Card(
            child: Padding(
              padding:
              EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    Icons
                        .admin_panel_settings,
                  ),
                  SizedBox(
                    width: 12,
                  ),
                  Expanded(
                    child: Text(
                      'You are the Host.\n'
                          'Members can use this room code to join.',
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(
            height: 30,
          ),

          SizedBox(
            width:
            double.infinity,
            height: 52,
            child:
            OutlinedButton.icon(
              style:
              OutlinedButton.styleFrom(
                foregroundColor:
                Colors.red,
                side:
                const BorderSide(
                  color: Colors.red,
                ),
              ),
              onPressed:
              isDismissing
                  ? null
                  : dismissGroup,
              icon: isDismissing
                  ? const SizedBox(
                width: 18,
                height: 18,
                child:
                CircularProgressIndicator(
                  strokeWidth: 2,
                ),
              )
                  : const Icon(
                Icons.group_off,
              ),
              label: Text(
                isDismissing
                    ? 'Dismissing...'
                    : 'Dismiss Group',
              ),
            ),
          ),

          const SizedBox(
            height: 20,
          ),
        ],
      ),
    );
  }
}

// ============================================================
// JOIN ROOM PAGE
// ============================================================

class JoinRoomPage extends StatefulWidget {
  const JoinRoomPage({
    super.key,
  });

  @override
  State<JoinRoomPage> createState() => _JoinRoomPageState();
}

class _JoinRoomPageState extends State<JoinRoomPage> {
  final roomController = TextEditingController();

  bool isJoining = false;

  Future<void> joinRoom() async {
    final roomCode = roomController.text
        .trim()
        .toUpperCase();

    if (roomCode.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a room code'),
        ),
      );

      return;
    }

    setState(() {
      isJoining = true;
    });

    try {
      final room = await supabase
          .from('rooms')
          .select()
          .eq(
        'room_code',
        roomCode,
      )
          .eq(
        'is_active',
        true,
      )
          .maybeSingle();

      if (!mounted) return;

      if (room == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Room not found or group has ended',
            ),
          ),
        );

        return;
      }

      // ======================================================
      // ROOM FOUND
      // ======================================================

      final hostId = room['host_id'] as String;
      final currentAartiId =
      room['current_aarti_id'] as String;

      // ======================================================
      // OPEN MEMBER ROOM
      // ======================================================

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => MemberRoomPage(
            roomCode: roomCode,
            hostId: hostId,
            currentAartiId: currentAartiId,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not join room: $e',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isJoining = false;
        });
      }
    }
  }

  @override
  void dispose() {
    roomController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Join Room'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.login,
              size: 80,
              color: Colors.orange,
            ),

            const SizedBox(height: 25),

            const Text(
              'Join Group Aarti',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 25),

            TextField(
              controller: roomController,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Room Code',
                hintText: 'Example: BUDWF',
                border: OutlineInputBorder(),
                prefixIcon: Icon(
                  Icons.meeting_room,
                ),
              ),
            ),

            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton.icon(
                onPressed:
                isJoining ? null : joinRoom,
                icon: isJoining
                    ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                )
                    : const Icon(
                  Icons.login,
                ),
                label: Text(
                  isJoining
                      ? 'Joining...'
                      : 'Join Room',
                  style: const TextStyle(
                    fontSize: 18,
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

// ============================================================
// MEMBER ROOM PAGE
// ============================================================

class MemberRoomPage extends StatefulWidget {
  final String roomCode;
  final String hostId;
  final String currentAartiId;

  const MemberRoomPage({
    super.key,
    required this.roomCode,
    required this.hostId,
    required this.currentAartiId,
  });

  @override
  State<MemberRoomPage> createState() =>
      _MemberRoomPageState();
}

class _MemberRoomPageState extends State<MemberRoomPage> {
  late String currentAartiId;

  RealtimeChannel? roomChannel;

  bool isConnected = false;

  @override
  void initState() {
    super.initState();

    currentAartiId = widget.currentAartiId;

    startRealtime();
  }

  // ==========================================================
  // START REALTIME
  // ==========================================================

  void startRealtime() {
    roomChannel = supabase
        .channel('member-room-${widget.roomCode}')
        .onPostgresChanges(
      event: PostgresChangeEvent.update,
      schema: 'public',
      table: 'rooms',
      callback: (payload) {
        final newRecord = payload.newRecord;

        // Make sure this update belongs to our room.
        if (newRecord['room_code'] != widget.roomCode) {
          return;
        }

        final newAartiId =
        newRecord['current_aarti_id'] as String?;

        final isActive =
        newRecord['is_active'] as bool?;

        // ======================================================
        // GROUP ENDED
        // ======================================================

        if (isActive == false) {
          if (!mounted) return;

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'The host has ended the Group Aarti.',
              ),
            ),
          );

          Navigator.pop(context);
          return;
        }

        // ======================================================
        // AARTI CHANGED
        // ======================================================

        if (newAartiId != null &&
            newAartiId != currentAartiId) {
          if (!mounted) return;

          setState(() {
            currentAartiId = newAartiId;
          });
        }
      },
    )
        .subscribe((status, error) {
      if (!mounted) return;

      setState(() {
        isConnected =
            status == RealtimeSubscribeStatus.subscribed;
      });

      if (error != null) {
        debugPrint(
          'Realtime error: $error',
        );
      }

      debugPrint(
        'Member room realtime status: $status',
      );
    });
  }

  // ==========================================================
  // CURRENT AARTI
  // ==========================================================

  Aarti? get currentAarti {
    try {
      return aartis.firstWhere(
            (aarti) => aarti.id == currentAartiId,
      );
    } catch (_) {
      return null;
    }
  }

  // ==========================================================
  // DISPOSE REALTIME
  // ==========================================================

  @override
  void dispose() {
    if (roomChannel != null) {
      supabase.removeChannel(roomChannel!);
    }

    super.dispose();
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    final aarti = currentAarti;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Member Room',
        ),
      ),
      body: aarti == null
          ? const Center(
        child: Text(
          'Aarti not found',
        ),
      )
          : ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // ==================================================
          // CONNECTION STATUS
          // ==================================================

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 15,
              vertical: 12,
            ),
            decoration: BoxDecoration(
              color: isConnected
                  ? Colors.green.withOpacity(0.12)
                  : Colors.orange.withOpacity(0.12),
              borderRadius:
              BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  isConnected
                      ? Icons.wifi
                      : Icons.sync,
                  color: isConnected
                      ? Colors.green
                      : Colors.orange,
                ),

                const SizedBox(
                  width: 10,
                ),

                Expanded(
                  child: Text(
                    isConnected
                        ? 'Connected to Host'
                        : 'Connecting to Host...',
                    style: const TextStyle(
                      fontWeight:
                      FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(
            height: 20,
          ),

          // ==================================================
          // ROOM CODE
          // ==================================================

          const Text(
            'Room Code',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.grey,
              fontSize: 15,
            ),
          ),

          const SizedBox(
            height: 5,
          ),

          Text(
            widget.roomCode,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              letterSpacing: 5,
            ),
          ),

          const SizedBox(
            height: 30,
          ),

          // ==================================================
          // CURRENT AARTI
          // ==================================================

          const Text(
            'Now Playing',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.grey,
              fontSize: 16,
            ),
          ),

          const SizedBox(
            height: 8,
          ),

          Text(
            aarti.name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(
            height: 8,
          ),

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 7,
            ),
            decoration: BoxDecoration(
              color: Colors.orange
                  .withOpacity(0.12),
              borderRadius:
              BorderRadius.circular(20),
            ),
            child: Text(
              aarti.category,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.orange,
                fontWeight:
                FontWeight.w600,
              ),
            ),
          ),

          const SizedBox(
            height: 25,
          ),

          // ==================================================
          // LYRICS
          // ==================================================

          Card(
            child: Padding(
              padding:
              const EdgeInsets.all(20),
              child: Text(
                aarti.lyrics,
                style: const TextStyle(
                  fontSize: 18,
                  height: 1.6,
                ),
              ),
            ),
          ),

          const SizedBox(
            height: 20,
          ),

          // ==================================================
          // READ ONLY MESSAGE
          // ==================================================

          const Center(
            child: Text(
              'Aarti is controlled by the host',
              style: TextStyle(
                color: Colors.grey,
                fontStyle:
                FontStyle.italic,
              ),
            ),
          ),
        ],
      ),
    );
  }
}


// ============================================================
// SEQUENCE LIST PAGE
// ============================================================

class SequenceListPage
    extends StatefulWidget {
  final List<AartiSequence> sequences;

  final Future<void> Function(
      List<AartiSequence>,
      ) onSequencesChanged;

  const SequenceListPage({
    super.key,
    required this.sequences,
    required this.onSequencesChanged,
  });

  @override
  State<SequenceListPage> createState() =>
      _SequenceListPageState();
}

class _SequenceListPageState
    extends State<SequenceListPage> {
  late List<AartiSequence> sequences;

  @override
  void initState() {
    super.initState();

    sequences =
        List.from(widget.sequences);
  }

  Future<void> createSequence() async {
    final result =
    await Navigator.push<
        AartiSequence>(
      context,
      MaterialPageRoute(
        builder: (context) =>
        const CreateSequencePage(),
      ),
    );

    if (result == null) {
      return;
    }

    setState(() {
      sequences.add(result);
    });

    await widget.onSequencesChanged(
      sequences,
    );
  }

  Future<void> editSequence(
      int index,
      ) async {
    final result =
    await Navigator.push<
        AartiSequence>(
      context,
      MaterialPageRoute(
        builder: (context) =>
            EditSequencePage(
              sequence: sequences[index],
            ),
      ),
    );

    if (result == null) {
      return;
    }

    setState(() {
      sequences[index] = result;
    });

    await widget.onSequencesChanged(
      sequences,
    );
  }

  Future<void> deleteSequence(
      int index,
      ) async {
    final shouldDelete =
    await showDialog<bool>(
      context: context,
      builder: (context) =>
          AlertDialog(
            title: const Text(
              'Delete Sequence?',
            ),
            content: Text(
              "Delete '${sequences[index].name}'?",
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(
                    context,
                    false,
                  );
                },
                child: const Text(
                  'Cancel',
                ),
              ),
              FilledButton(
                onPressed: () {
                  Navigator.pop(
                    context,
                    true,
                  );
                },
                child: const Text(
                  'Delete',
                ),
              ),
            ],
          ),
    );

    if (shouldDelete != true) {
      return;
    }

    setState(() {
      sequences.removeAt(index);
    });

    await widget.onSequencesChanged(
      sequences,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'My Aarti Sequences',
        ),
      ),
      floatingActionButton:
      FloatingActionButton.extended(
        onPressed:
        createSequence,
        icon:
        const Icon(Icons.add),
        label:
        const Text('Create'),
      ),
      body: sequences.isEmpty
          ? const Center(
        child: Text(
          'No Aarti sequences yet.\n\n'
              'Create one for your Wadi Aarti order.',
          textAlign:
          TextAlign.center,
          style:
          TextStyle(
            fontSize: 17,
          ),
        ),
      )
          : ListView.builder(
        padding:
        const EdgeInsets.all(12),
        itemCount:
        sequences.length,
        itemBuilder:
            (context, index) {
          final sequence =
          sequences[index];

          return Card(
            margin:
            const EdgeInsets.only(
              bottom: 12,
            ),
            child: ListTile(
              leading:
              CircleAvatar(
                child: Text(
                  '${index + 1}',
                ),
              ),
              title: Text(
                sequence.name,
                style:
                const TextStyle(
                  fontWeight:
                  FontWeight.bold,
                ),
              ),
              subtitle: Text(
                '${sequence.aartiIds.length} Aartis',
              ),
              trailing: Row(
                mainAxisSize:
                MainAxisSize.min,
                children: [
                  IconButton(
                    icon:
                    const Icon(
                      Icons.edit,
                    ),
                    onPressed: () {
                      editSequence(
                        index,
                      );
                    },
                  ),
                  IconButton(
                    icon:
                    const Icon(
                      Icons
                          .delete_outline,
                    ),
                    onPressed: () {
                      deleteSequence(
                        index,
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ============================================================
// CREATE SEQUENCE PAGE
// ============================================================

class CreateSequencePage
    extends StatefulWidget {
  const CreateSequencePage({
    super.key,
  });

  @override
  State<CreateSequencePage> createState() =>
      _CreateSequencePageState();
}

class _CreateSequencePageState
    extends State<CreateSequencePage> {
  final nameController =
  TextEditingController();

  List<String> orderedAartiIds = [];

  Aarti? getAarti(String id) {
    for (final aarti in aartis) {
      if (aarti.id == id) {
        return aarti;
      }
    }

    return null;
  }

  void addAarti() {
    final available = aartis
        .where(
          (aarti) =>
      !orderedAartiIds
          .contains(aarti.id),
    )
        .toList();

    if (available.isEmpty) {
      return;
    }

    showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: ListView(
            padding:
            const EdgeInsets.all(16),
            children: [
              const Text(
                'Add Aarti',
                style:
                TextStyle(
                  fontSize: 22,
                  fontWeight:
                  FontWeight.bold,
                ),
              ),

              const SizedBox(
                height: 10,
              ),

              for (final aarti
              in available)
                ListTile(
                  leading:
                  const CircleAvatar(
                    child: Icon(
                      Icons.music_note,
                    ),
                  ),
                  title:
                  Text(aarti.name),
                  subtitle:
                  Text(aarti.category),
                  onTap: () {
                    setState(() {
                      orderedAartiIds
                          .add(aarti.id);
                    });

                    Navigator.pop(
                      context,
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  void saveSequence() {
    final name =
    nameController.text.trim();

    if (name.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(
        const SnackBar(
          content: Text(
            'Enter a sequence name',
          ),
        ),
      );

      return;
    }

    if (orderedAartiIds.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(
        const SnackBar(
          content: Text(
            'Add at least one Aarti',
          ),
        ),
      );

      return;
    }

    Navigator.pop(
      context,
      AartiSequence(
        name: name,
        aartiIds:
        List<String>.from(
          orderedAartiIds,
        ),
      ),
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title:
        const Text(
          'Create Sequence',
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding:
            const EdgeInsets.all(16),
            child: TextField(
              controller:
              nameController,
              decoration:
              const InputDecoration(
                labelText:
                'Sequence Name',
                hintText:
                'Example: Wadi Aarti',
                border:
                OutlineInputBorder(),
              ),
            ),
          ),

          const Padding(
            padding:
            EdgeInsets.symmetric(
              horizontal: 16,
            ),
            child: Align(
              alignment:
              Alignment.centerLeft,
              child: Text(
                'Aarti Order',
                style:
                TextStyle(
                  fontSize: 18,
                  fontWeight:
                  FontWeight.bold,
                ),
              ),
            ),
          ),

          const SizedBox(
            height: 8,
          ),

          Expanded(
            child:
            orderedAartiIds.isEmpty
                ? const Center(
              child: Text(
                'No Aartis added',
              ),
            )
                : ReorderableListView
                .builder(
              padding:
              const EdgeInsets
                  .all(
                16,
              ),
              itemCount:
              orderedAartiIds
                  .length,
              onReorder:
                  (oldIndex,
                  newIndex) {
                setState(() {
                  if (newIndex >
                      oldIndex) {
                    newIndex--;
                  }

                  final item =
                  orderedAartiIds
                      .removeAt(
                    oldIndex,
                  );

                  orderedAartiIds
                      .insert(
                    newIndex,
                    item,
                  );
                });
              },
              itemBuilder:
                  (context,
                  index) {
                final aarti =
                getAarti(
                  orderedAartiIds[
                  index],
                );

                return Card(
                  key: ValueKey(
                    orderedAartiIds[
                    index],
                  ),
                  child:
                  ListTile(
                    leading:
                    CircleAvatar(
                      child:
                      Text(
                        '${index + 1}',
                      ),
                    ),
                    title: Text(
                      aarti?.name ??
                          'Unknown Aarti',
                    ),
                    subtitle:
                    Text(
                      aarti?.category ??
                          '',
                    ),
                    trailing:
                    const Icon(
                      Icons
                          .drag_handle,
                    ),
                  ),
                );
              },
            ),
          ),

          SafeArea(
            child: Padding(
              padding:
              const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child:
                    OutlinedButton.icon(
                      onPressed:
                      addAarti,
                      icon:
                      const Icon(
                        Icons.add,
                      ),
                      label:
                      const Text(
                        'Add Aarti',
                      ),
                    ),
                  ),

                  const SizedBox(
                    width: 12,
                  ),

                  Expanded(
                    child:
                    ElevatedButton.icon(
                      onPressed:
                      saveSequence,
                      icon:
                      const Icon(
                        Icons.save,
                      ),
                      label:
                      const Text(
                        'Save',
                      ),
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

// ============================================================
// EDIT SEQUENCE PAGE
// ============================================================

class EditSequencePage
    extends StatefulWidget {
  final AartiSequence sequence;

  const EditSequencePage({
    super.key,
    required this.sequence,
  });

  @override
  State<EditSequencePage> createState() =>
      _EditSequencePageState();
}

class _EditSequencePageState
    extends State<EditSequencePage> {
  late TextEditingController
  nameController;

  late List<String>
  orderedAartiIds;

  @override
  void initState() {
    super.initState();

    nameController =
        TextEditingController(
          text: widget.sequence.name,
        );

    orderedAartiIds =
    List<String>.from(
      widget.sequence.aartiIds,
    );
  }

  Aarti? getAarti(String id) {
    for (final aarti in aartis) {
      if (aarti.id == id) {
        return aarti;
      }
    }

    return null;
  }

  void addAarti() {
    final available = aartis
        .where(
          (aarti) =>
      !orderedAartiIds
          .contains(aarti.id),
    )
        .toList();

    if (available.isEmpty) {
      return;
    }

    showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: ListView(
            padding:
            const EdgeInsets.all(16),
            children: [
              const Text(
                'Add Aarti',
                style:
                TextStyle(
                  fontSize: 22,
                  fontWeight:
                  FontWeight.bold,
                ),
              ),

              const SizedBox(
                height: 10,
              ),

              for (final aarti
              in available)
                ListTile(
                  leading:
                  const CircleAvatar(
                    child: Icon(
                      Icons.music_note,
                    ),
                  ),
                  title:
                  Text(aarti.name),
                  subtitle:
                  Text(aarti.category),
                  onTap: () {
                    setState(() {
                      orderedAartiIds
                          .add(aarti.id);
                    });

                    Navigator.pop(
                      context,
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  void saveChanges() {
    final name =
    nameController.text.trim();

    if (name.isEmpty ||
        orderedAartiIds.isEmpty) {
      return;
    }

    Navigator.pop(
      context,
      AartiSequence(
        name: name,
        aartiIds:
        List<String>.from(
          orderedAartiIds,
        ),
      ),
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title:
        const Text(
          'Edit Sequence',
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding:
            const EdgeInsets.all(16),
            child: TextField(
              controller:
              nameController,
              decoration:
              const InputDecoration(
                labelText:
                'Sequence Name',
                border:
                OutlineInputBorder(),
              ),
            ),
          ),

          Expanded(
            child:
            ReorderableListView.builder(
              padding:
              const EdgeInsets.all(16),
              itemCount:
              orderedAartiIds.length,
              onReorder:
                  (oldIndex,
                  newIndex) {
                setState(() {
                  if (newIndex >
                      oldIndex) {
                    newIndex--;
                  }

                  final item =
                  orderedAartiIds
                      .removeAt(
                    oldIndex,
                  );

                  orderedAartiIds
                      .insert(
                    newIndex,
                    item,
                  );
                });
              },
              itemBuilder:
                  (context, index) {
                final aarti =
                getAarti(
                  orderedAartiIds[
                  index],
                );

                return Card(
                  key: ValueKey(
                    orderedAartiIds[
                    index],
                  ),
                  child: ListTile(
                    leading:
                    CircleAvatar(
                      child: Text(
                        '${index + 1}',
                      ),
                    ),
                    title: Text(
                      aarti?.name ??
                          'Unknown Aarti',
                    ),
                    subtitle: Text(
                      aarti?.category ??
                          '',
                    ),
                    trailing:
                    const Icon(
                      Icons.drag_handle,
                    ),
                  ),
                );
              },
            ),
          ),

          SafeArea(
            child: Padding(
              padding:
              const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child:
                    OutlinedButton.icon(
                      onPressed:
                      addAarti,
                      icon:
                      const Icon(
                        Icons.add,
                      ),
                      label:
                      const Text(
                        'Add Aarti',
                      ),
                    ),
                  ),

                  const SizedBox(
                    width: 12,
                  ),

                  Expanded(
                    child:
                    ElevatedButton.icon(
                      onPressed:
                      saveChanges,
                      icon:
                      const Icon(
                        Icons.save,
                      ),
                      label:
                      const Text(
                        'Save Changes',
                      ),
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
