import 'package:flutter/material.dart';

import 'lyrics_service.dart';
import 'player_controller.dart';

class LyricsScreen extends StatefulWidget {
  final LyricsService lyricsService;
  const LyricsScreen({super.key, required this.lyricsService});

  @override
  State<LyricsScreen> createState() => _LyricsScreenState();
}

class _LyricsScreenState extends State<LyricsScreen> {
  late Future<Lyrics> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<Lyrics> _load() {
    final player = PlayerScope.of(context);
    final track = player.current;
    if (track == null) return Future.value(Lyrics.empty());
    return widget.lyricsService.fetch(
      artist: track.artist,
      title: track.title,
      album: track.album,
      duration: player.duration > Duration.zero ? player.duration : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final player = PlayerScope.of(context);
    final track = player.current;

    return Scaffold(
      backgroundColor: const Color(0xFF0a0a0a),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text('Текст песни', style: TextStyle(color: Colors.white)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: () => setState(() => _future = _load()),
          ),
        ],
      ),
      body: track == null
          ? const Center(child: Text('Ничего не играет', style: TextStyle(color: Colors.white54)))
          : FutureBuilder<Lyrics>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: Colors.white));
                }
                final lyrics = snapshot.data ?? Lyrics.empty();
                if (lyrics.plain.isEmpty && lyrics.synced.isEmpty) {
                  return const Center(child: Text('Текст не найден', style: TextStyle(color: Colors.white54)));
                }

                if (lyrics.isSynced) {
                  return _SyncedLyrics(
                    lines: lyrics.synced,
                    position: player.position,
                  );
                }

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    lyrics.plain,
                    style: const TextStyle(color: Colors.white, fontSize: 18, height: 1.7),
                    textAlign: TextAlign.center,
                  ),
                );
              },
            ),
    );
  }
}

class _SyncedLyrics extends StatelessWidget {
  final List<LyricLine> lines;
  final Duration position;

  const _SyncedLyrics({required this.lines, required this.position});

  @override
  Widget build(BuildContext context) {
    var active = 0;
    for (var i = 0; i < lines.length; i++) {
      if (lines[i].time <= position) active = i;
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      itemCount: lines.length,
      itemBuilder: (context, i) {
        final isActive = i == active;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            lines[i].text,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isActive ? Colors.white : Colors.white38,
              fontSize: isActive ? 22 : 17,
              fontWeight: isActive ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        );
      },
    );
  }
}