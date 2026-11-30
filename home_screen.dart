import 'package:flutter/material.dart';

import 'deezer_service.dart';
import 'player_controller.dart';
import 'track_model.dart';

class HomeScreen extends StatefulWidget {
  final DeezerService deezer;
  const HomeScreen({super.key, required this.deezer});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<List<Track>> _chartFuture;

  @override
  void initState() {
    super.initState();
    _chartFuture = widget.deezer.chartTracks(limit: 50);
  }

  void _refresh() {
    setState(() => _chartFuture = widget.deezer.chartTracks(limit: 50));
  }

  @override
  Widget build(BuildContext context) {
    final player = PlayerScope.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFF0a0a0a),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Главная', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _refresh,
          ),
        ],
      ),
      body: FutureBuilder<List<Track>>(
        future: _chartFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Colors.white));
          }
          if (snapshot.hasError) {
            return _errorView(snapshot.error);
          }
          final tracks = snapshot.data ?? [];
          if (tracks.isEmpty) {
            return const Center(
              child: Text('Чарты пусты', style: TextStyle(color: Colors.white70)),
            );
          }
          return RefreshIndicator(
            onRefresh: () async => _refresh(),
            child: ListView.builder(
              padding: const EdgeInsets.only(bottom: 120),
              itemCount: tracks.length,
              itemBuilder: (context, i) {
                final track = tracks[i];
                return _TrackTile(
                  track: track,
                  rank: i + 1,
                  onTap: () => player.playTrack(track, queue: tracks),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _errorView(Object? error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off, color: Colors.white54, size: 48),
            const SizedBox(height: 16),
            Text(
              'Не удалось загрузить чарты',
              style: const TextStyle(color: Colors.white70, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Text('$error', style: const TextStyle(color: Colors.white38, fontSize: 12)),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _refresh,
              child: const Text('Повторить'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrackTile extends StatelessWidget {
  final Track track;
  final int rank;
  final VoidCallback onTap;

  const _TrackTile({required this.track, required this.rank, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 24,
            child: Text(
              '$rank',
              style: const TextStyle(color: Colors.white54, fontWeight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(width: 8),
          _art(track),
        ],
      ),
      title: Text(
        track.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: Colors.white),
      ),
      subtitle: Text(
        track.artist,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: Color(0xFFaaaaaa)),
      ),
      trailing: Text(track.displayDuration, style: const TextStyle(color: Colors.white54)),
      onTap: onTap,
    );
  }

  Widget _art(Track track) {
    const size = 48.0;
    if (track.coverBytes != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.memory(track.coverBytes!, width: size, height: size, fit: BoxFit.cover),
      );
    }
    if (track.coverUrl != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.network(track.coverUrl!, width: size, height: size, fit: BoxFit.cover),
      );
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF1a1a1a),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF333333)),
      ),
      child: const Center(child: Icon(Icons.music_note, color: Color(0xFF444444))),
    );
  }
}