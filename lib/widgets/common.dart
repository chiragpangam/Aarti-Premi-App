import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../models/aarti.dart';
import '../services/app_store.dart';

void showMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

/// Turns a technical error into something a person can act on.
String describeError(Object error) {
  final text = error.toString();
  if (text.contains('SocketException') ||
      text.contains('Failed host lookup') ||
      text.contains('ClientException') ||
      text.contains('TimeoutException')) {
    return 'No connection. Check your internet and try again.';
  }
  if (text.contains('anonymous_provider_disabled') ||
      text.contains('Anonymous sign-ins are disabled')) {
    return 'Turn on Anonymous sign-ins in Supabase first (see README).';
  }
  return text.replaceFirst('Exception: ', '');
}

/// Keeps the phone awake while [child] is shown, so it does not lock in the
/// middle of an Aarti.
class KeepScreenOn extends StatefulWidget {
  const KeepScreenOn({super.key, required this.child});

  final Widget child;

  @override
  State<KeepScreenOn> createState() => _KeepScreenOnState();
}

class _KeepScreenOnState extends State<KeepScreenOn> {
  static int _screens = 0; // Several of these screens can be stacked.

  static Future<void> _apply(bool on) async {
    try {
      await WakelockPlus.toggle(enable: on);
    } catch (_) {
      // Not supported on this device. Reading still works.
    }
  }

  @override
  void initState() {
    super.initState();
    if (_screens++ == 0) _apply(true);
  }

  @override
  void dispose() {
    if (--_screens == 0) _apply(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The heart. Every heart listens to the same favorites, so they always agree.
/// Tapping it never opens the Aarti.
class FavoriteButton extends StatelessWidget {
  const FavoriteButton(this.aartiId, {super.key});

  final String aartiId;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Set<String>>(
      valueListenable: AppStore.instance.favorites,
      builder: (context, favorites, child) {
        final isFavorite = favorites.contains(aartiId);
        return IconButton(
          tooltip: isFavorite ? 'Remove from favorites' : 'Add to favorites',
          icon: Icon(
            isFavorite ? Icons.favorite : Icons.favorite_border,
            color: isFavorite ? Colors.red : null,
          ),
          onPressed: () => AppStore.instance.toggleFavorite(aartiId),
        );
      },
    );
  }
}

class AartiCard extends StatelessWidget {
  const AartiCard({
    super.key,
    required this.aarti,
    required this.onTap,
    this.leading,
  });

  final Aarti aarti;
  final VoidCallback onTap;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: leading ?? const CircleAvatar(child: Icon(Icons.music_note)),
        title: Text(
          aarti.name,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(aarti.category),
        trailing: FavoriteButton(aarti.id),
        onTap: onTap,
      ),
    );
  }
}

class TextSizeButtons extends StatelessWidget {
  const TextSizeButtons({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Smaller text',
          icon: const Icon(Icons.text_decrease),
          onPressed: () => AppStore.instance.changeLyricsSize(-2),
        ),
        IconButton(
          tooltip: 'Bigger text',
          icon: const Icon(Icons.text_increase),
          onPressed: () => AppStore.instance.changeLyricsSize(2),
        ),
      ],
    );
  }
}

/// Large, centred lyrics: the thing people actually look at.
class LyricsView extends StatelessWidget {
  const LyricsView(this.aarti, {super.key, this.footer = const []});

  final Aarti aarti;
  final List<Widget> footer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ValueListenableBuilder<double>(
      valueListenable: AppStore.instance.lyricsSize,
      builder: (context, size, child) => ListView(
        // A new Aarti always starts at the top.
        key: ValueKey(aarti.id),
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            aarti.name,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            aarti.category,
            textAlign: TextAlign.center,
            style: TextStyle(color: theme.colorScheme.primary),
          ),
          const SizedBox(height: 24),
          Text(
            aarti.lyrics.trim(),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: size, height: 1.7),
          ),
          const SizedBox(height: 32),
          ...footer,
        ],
      ),
    );
  }
}
