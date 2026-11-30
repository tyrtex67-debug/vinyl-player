import 'package:flutter/material.dart';

import 'deezer_service.dart';
import 'library_repository.dart';
import 'link_import_service.dart';
import 'local_music_service.dart';
import 'playlist_model.dart';
import 'player_controller.dart';
import 'track_model.dart';

class LibraryScreen extends StatefulWidget {
  final LibraryRepository repository;
  final LocalMusicService localMusic;
  final LinkImportService linkImport;

  const LibraryScreen({
    super.key,
    required this.repository,
    required this.localMusic,
    required this.linkImport,
  });

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  List<Track> _favorites = [];
  List<Track> _downloaded = [];
  List<Playlist> _playlists = [];

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    setState(() {
      _favorites = widget.repository.getFavorites();
      _downloaded = widget.repository.getDownloaded();
      _playlists = widget.repository.getPlaylists();
    });
  }

  Future<void> _uploadAudio() async {
    final player = PlayerScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final tracks = await widget.localMusic.pickAndImportAudio();
    if (tracks.isEmpty) return;
    await widget.repository.addAllDownloaded(tracks);
    _reload();
    messenger.showSnackBar(
      SnackBar(content: Text('Добавлено треков: ${tracks.length}')),
    );
    await player.setQueue(tracks);
  }

  Future<void> _importByLink() async {
    final messenger = ScaffoldMessenger.of(context);
    final url = await _askLink();
    if (url == null || url.trim().isEmpty) return;

    messenger.showSnackBar(const SnackBar(content: Text('Импорт...')));
    try {
      final tracks = await widget.linkImport.importFromLink(url);
      if (tracks.isEmpty) {
        messenger.showSnackBar(const SnackBar(content: Text('Треки не найдены')));
        return;
      }
      await widget.repository.addAllDownloaded(tracks);
      _reload();
      messenger.showSnackBar(SnackBar(content: Text('Импортировано треков: ${tracks.length}')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Ошибка импорта: $e')));
    }
  }

  Future<String?> _askLink() async {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1a1a1a),
        title: const Text('Импорт по ссылке', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'https://...',
            hintStyle: TextStyle(color: Colors.white38),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: const Text('Импорт'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final player = PlayerScope.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFF0a0a0a),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Медиатека', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 140),
        children: [
          Row(
            children: [
              Expanded(
                child: _actionButton(
                  icon: Icons.upload_file,
                  label: 'Загрузить аудиофайлы',
                  onTap: _uploadAudio,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _actionButton(
                  icon: Icons.link,
                  label: 'Импорт по ссылке',
                  onTap: _importByLink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _tile(
            icon: Icons.favorite,
            title: 'Избранное',
            subtitle: '${_favorites.length} треков',
            onTap: () => _openTracks(context, 'Избранное', _favorites, player),
          ),
          _tile(
            icon: Icons.playlist_play,
            title: 'Мои плейлисты',
            subtitle: '${_playlists.length} плейлистов',
            onTap: () => _openPlaylists(context, player),
          ),
          _tile(
            icon: Icons.download,
            title: 'Загруженные треки',
            subtitle: '${_downloaded.length} треков',
            onTap: () => _openTracks(context, 'Загруженные треки', _downloaded, player),
          ),
        ],
      ),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.07),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.08)),
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white, size: 28),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 4),
      leading: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: const Color(0xFF1a1a1a),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFF333333)),
        ),
        child: Center(child: Icon(icon, color: Colors.white70)),
      ),
      title: Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle, style: const TextStyle(color: Color(0xFFaaaaaa))),
      trailing: const Icon(Icons.chevron_right, color: Colors.white54),
      onTap: onTap,
    );
  }

  void _openTracks(BuildContext context, String title, List<Track> tracks, PlayerController player) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _TrackListScreen(
          title: title,
          tracks: tracks,
          player: player,
        ),
      ),
    );
  }

  void _openPlaylists(BuildContext context, PlayerController player) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _PlaylistsScreen(
          repository: widget.repository,
          player: player,
          onChanged: _reload,
        ),
      ),
    );
  }
}

class _TrackListScreen extends StatelessWidget {
  final String title;
  final List<Track> tracks;
  final PlayerController player;

  const _TrackListScreen({required this.title, required this.tracks, required this.player});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0a0a0a),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(title, style: const TextStyle(color: Colors.white)),
      ),
      body: tracks.isEmpty
          ? const Center(child: Text('Пусто', style: TextStyle(color: Colors.white54)))
          : ListView.builder(
              padding: const EdgeInsets.only(bottom: 120),
              itemCount: tracks.length,
              itemBuilder: (context, i) {
                final track = tracks[i];
                return ListTile(
                  title: Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white)),
                  subtitle: Text(track.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFFaaaaaa))),
                  trailing: Text(track.displayDuration, style: const TextStyle(color: Colors.white54)),
                  onTap: () => player.playTrack(track, queue: tracks),
                );
              },
            ),
    );
  }
}

class _PlaylistsScreen extends StatefulWidget {
  final LibraryRepository repository;
  final PlayerController player;
  final VoidCallback onChanged;

  const _PlaylistsScreen({required this.repository, required this.player, required this.onChanged});

  @override
  State<_PlaylistsScreen> createState() => _PlaylistsScreenState();
}

class _PlaylistsScreenState extends State<_PlaylistsScreen> {
  List<Playlist> _playlists = [];

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    setState(() => _playlists = widget.repository.getPlaylists());
    widget.onChanged();
  }

  Future<void> _create() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1a1a1a),
        title: const Text('Новый плейлист', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(hintText: 'Название', hintStyle: TextStyle(color: Colors.white38)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Отмена')),
          FilledButton(onPressed: () => Navigator.of(context).pop(controller.text), child: const Text('Создать')),
        ],
      ),
    );
    if (name == null || name.trim().isEmpty) return;
    await widget.repository.createPlaylist(name.trim());
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0a0a0a),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text('Мои плейлисты', style: TextStyle(color: Colors.white)),
        actions: [IconButton(icon: const Icon(Icons.add, color: Colors.white), onPressed: _create)],
      ),
      body: _playlists.isEmpty
          ? const Center(child: Text('Нет плейлистов', style: TextStyle(color: Colors.white54)))
          : ListView.builder(
              padding: const EdgeInsets.only(bottom: 120),
              itemCount: _playlists.length,
              itemBuilder: (context, i) {
                final playlist = _playlists[i];
                return ListTile(
                  leading: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1a1a1a),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFF333333)),
                    ),
                    child: const Center(child: Icon(Icons.queue_music, color: Colors.white70)),
                  ),
                  title: Text(playlist.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                  subtitle: Text('${playlist.tracks.length} треков', style: const TextStyle(color: Color(0xFFaaaaaa))),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.white54),
                    onPressed: () async {
                      await widget.repository.deletePlaylist(playlist.id);
                      _reload();
                    },
                  ),
                  onTap: () {
                    if (playlist.tracks.isEmpty) return;
                    widget.player.setQueue(playlist.tracks);
                  },
                );
              },
            ),
    );
  }
}