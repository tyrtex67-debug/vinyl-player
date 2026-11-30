import 'dart:async';

import 'package:flutter/material.dart';

import 'deezer_service.dart';
import 'player_controller.dart';
import 'track_model.dart';

class SearchScreen extends StatefulWidget {
  final DeezerService deezer;
  final List<Track> localTracks;

  const SearchScreen({
    super.key,
    required this.deezer,
    this.localTracks = const [],
  });

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;
  List<Track> _deezerResults = [];
  List<Track> _localResults = [];
  bool _loading = false;
  String _query = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _query = value;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _runSearch);
  }


  Future<void> _runSearch() async {
    final query = _query.trim();
    if (query.isEmpty) {
      setState(() {
        _deezerResults = [];
        _localResults = [];
        _loading = false;
      });
      return;
    }

    setState(() => _loading = true);

    _localResults = widget.localTracks
        .where((t) =>
            t.title.toLowerCase().contains(query.toLowerCase()) ||
            t.artist.toLowerCase().contains(query.toLowerCase()) ||
            (t.album?.toLowerCase().contains(query.toLowerCase()) ?? false))
        .toList();

    try {
      final results = await widget.deezer.searchTracks(query, limit: 30);
      if (!mounted) return;
      setState(() {
        _deezerResults = results;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _deezerResults = [];
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final player = PlayerScope.of(context);
    final hasQuery = _query.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: const Color(0xFF0a0a0a),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Поиск', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _controller,
              onChanged: _onChanged,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Треки, исполнители, альбомы...',
                hintStyle: const TextStyle(color: Colors.white38),
                prefixIcon: const Icon(Icons.search, color: Colors.white54),
                suffixIcon: hasQuery
                    ? IconButton(
                        icon: const Icon(Icons.clear, color: Colors.white54),
                        onPressed: () {
                          _controller.clear();
                          _onChanged('');
                        },
                      )
                    : null,
                filled: true,
                fillColor: Colors.white.withOpacity(0.07),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          if (_loading) const LinearProgressIndicator(minHeight: 2, color: Colors.white),
          Expanded(
            child: !hasQuery
                ? const Center(
                    child: Text('Начните вводить запрос', style: TextStyle(color: Colors.white54)),
                  )
                : ListView(
                    padding: const EdgeInsets.only(bottom: 120),
                    children: [
                      if (_localResults.isNotEmpty) ...[
                        _sectionHeader('Локальные треки'),
                        ..._localResults.map((t) => _SearchTile(
                              track: t,
                              onTap: () => player.playTrack(t, queue: _localResults),
                            )),
                      ],
                      if (_deezerResults.isNotEmpty) ...[
                        _sectionHeader('Deezer'),
                        ..._deezerResults.map((t) => _SearchTile(
                              track: t,
                              onTap: () => player.playTrack(t, queue: _deezerResults),
                            )),
                      ],
                      if (!_loading && _deezerResults.isEmpty && _localResults.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(32),
                          child: Center(
                            child: Text('Ничего не найдено', style: TextStyle(color: Colors.white54)),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white70,
          fontSize: 13,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _SearchTile extends StatelessWidget {
  final Track track;
  final VoidCallback onTap;

  const _SearchTile({required this.track, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: _art(track),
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