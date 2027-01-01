import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../data/aarti_data.dart';
import '../models/aarti.dart';
import '../services/app_store.dart';
import '../services/library.dart';
import '../services/room_sync.dart';
import '../services/sessions.dart';
import '../widgets/common.dart';
import 'aarti_list_screen.dart';
import 'group_screen.dart';
import 'host_screen.dart';
import 'member_screen.dart';
import 'reader_screen.dart';
import 'sequences_screen.dart';

/// Lets the home screen know when you come back to it.
final routeObserver = RouteObserver<ModalRoute<void>>();

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with WidgetsBindingObserver, RouteAware {
  String? _nowCode; // The room that _nowName belongs to.
  String? _nowName;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkRoom();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    routeObserver.subscribe(this, ModalRoute.of(context)!);
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didPopNext() => _checkRoom();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _checkRoom();
  }

  /// Forgets a saved room that has ended, and reads what it shows now.
  Future<void> _checkRoom() async {
    final room = AppStore.instance.room.value;
    if (room == null) return;
    try {
      final id = await fetchRoomAartiId(room.code);
      if (id == null) {
        await AppStore.instance.clearRoom(room.code);
      } else if (mounted) {
        setState(() {
          _nowCode = room.code;
          _nowName = aartiById(id)?.name;
        });
      }
    } catch (_) {
      // No internet: keep the room and check again later.
    }
  }

  void _open(Widget screen) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (context) => screen),
    );
  }

  Widget _menuCard(
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(child: Icon(icon)),
        title: Text(
          title,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }

  Widget _groupCard() {
    return ListenableBuilder(
      listenable: Listenable.merge([
        AppStore.instance.room,
        OfflineHostSession.active,
      ]),
      builder: (context, child) {
        final offline = OfflineHostSession.active.value;
        final room = AppStore.instance.room.value;

        if (offline != null) {
          return _menuCard(
            Icons.wifi_tethering,
            'Offline group is running',
            'You are the host. Tap to control it.',
            () => _open(HostScreen(session: offline)),
          );
        }
        if (room == null) {
          return _menuCard(
            Icons.groups,
            'Group Aarti',
            'Create or join a shared Aarti',
            () => _open(const GroupScreen()),
          );
        }

        final now = _nowCode == room.code && _nowName != null
            ? '\nNow: $_nowName'
            : '';

        final Widget card;
        if (room.isHost) {
          card = _menuCard(
            Icons.groups,
            'Your group: ${room.code}',
            'You are the host$now',
            () => _open(
              HostScreen(session: OnlineHostSession(room.code, room.hostId!)),
            ),
          );
        } else {
          card = _menuCard(
            Icons.login,
            'Rejoin group ${room.code}',
            'You are a member$now',
            () => _open(
              MemberScreen(createSession: () => OnlineMemberSession(room.code)),
            ),
          );
        }

        if (kIsWeb) return card;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            card,
            TextButton.icon(
              onPressed: () => _open(const GroupScreen(offlineOnly: true)),
              icon: const Icon(Icons.wifi_tethering),
              label: const Text('No internet? Use an offline group'),
            ),
          ],
        );
      },
    );
  }

  Widget _heading(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 10),
      child: Text(
        text,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _categoryCard(AartiCategory category) {
    final count = aartisIn(category.name).length;

    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _open(
          AartiListScreen(
            title: '${category.emoji} ${category.name}',
            items: () => aartisIn(category.name),
            emptyText: 'No ${category.name} Aartis yet.',
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(category.emoji, style: const TextStyle(fontSize: 28)),
            Text(
              category.name,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            Text(count == 1 ? '1 Aarti' : '$count Aartis'),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '🕉️ Aarti App',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Search',
            icon: const Icon(Icons.search),
            onPressed: () =>
                showSearch(context: context, delegate: AartiSearch()),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _groupCard(),
          _menuCard(
            Icons.favorite,
            'Favorites',
            'Your saved Aartis',
            () => _open(
              AartiListScreen(
                title: 'Favorites',
                items: () => aartis
                    .where(
                      (aarti) =>
                          AppStore.instance.favorites.value.contains(aarti.id),
                    )
                    .toList(),
                emptyText:
                    'No favorites yet.\nTap the heart next to an Aarti to save it here.',
              ),
            ),
          ),
          _menuCard(
            Icons.playlist_play,
            'My Aarti Sequences',
            'Set the order for your group',
            () => _open(const SequencesScreen()),
          ),
          _heading('Categories'),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.25,
            children: [
              for (final category in categories) _categoryCard(category),
            ],
          ),
          _heading('All Aartis'),
          for (var i = 0; i < aartis.length; i++)
            AartiCard(
              aarti: aartis[i],
              onTap: () => openReader(context, aartis, i),
            ),
        ],
      ),
    );
  }
}
