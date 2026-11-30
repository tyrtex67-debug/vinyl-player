import 'dart:convert';

import 'package:http/http.dart' as http;

class Lyrics {
  final String plain;
  final List<LyricLine> synced;

  Lyrics({required this.plain, required this.synced});

  bool get isSynced => synced.isNotEmpty;

  factory Lyrics.empty() => Lyrics(plain: '', synced: const []);
}

class LyricLine {
  final Duration time;
  final String text;
  const LyricLine(this.time, this.text);
}

class LyricsService {
  static const String _base = 'https://lrclib.net/api';
  final http.Client _client;

  LyricsService({http.Client? client}) : _client = client ?? http.Client();

  Future<Lyrics> fetch({
    required String artist,
    required String title,
    String? album,
    Duration? duration,
  }) async {
    final query = {
      'artist_name': artist,
      'track_name': title,
      if (album != null && album.isNotEmpty) 'album_name': album,
      if (duration != null) 'duration': '${duration.inSeconds}',
    };

    // 1) Точный поиск
    try {
      final exact = await _client.get(
        Uri.parse('$_base/get').replace(queryParameters: query),
        headers: const {'Accept': 'application/json'},
      );
      if (exact.statusCode == 200) {
        final lyrics = _fromJson(json.decode(exact.body) as Map<String, dynamic>);
        if (lyrics.plain.isNotEmpty || lyrics.synced.isNotEmpty) return lyrics;
      }
    } catch (_) {}

    // 2) Полнотекстовый поиск
    try {
      final search = await _client.get(
        Uri.parse('$_base/search').replace(queryParameters: query),
        headers: const {'Accept': 'application/json'},
      );
      if (search.statusCode == 200) {
        final list = json.decode(search.body) as List? ?? [];
        for (final item in list.whereType<Map<String, dynamic>>()) {
          final lyrics = _fromJson(item);
          if (lyrics.plain.isNotEmpty || lyrics.synced.isNotEmpty) return lyrics;
        }
      }
    } catch (_) {}

    return Lyrics.empty();
  }

  Lyrics _fromJson(Map<String, dynamic> json) {
    final plain = (json['plainLyrics'] as String?)?.trim() ?? '';
    final syncedRaw = (json['syncedLyrics'] as String?)?.trim() ?? '';
    return Lyrics(
      plain: plain.isNotEmpty ? plain : _stripLrc(syncedRaw),
      synced: syncedRaw.isNotEmpty ? _parseLrc(syncedRaw) : const [],
    );
  }

  String _stripLrc(String lrc) {
    return lrc
        .split('\n')
        .map((l) => l.replaceAll(RegExp(r'\[\d{1,2}:\d{2}(?:\.\d{1,3})?\]'), '').trim())
        .where((l) => l.isNotEmpty)
        .join('\n');
  }

  List<LyricLine> _parseLrc(String lrc) {
    final regex = RegExp(r'\[(\d{1,2}):(\d{2})(?:\.(\d{1,3}))?\]');
    final lines = <LyricLine>[];
    for (final raw in lrc.split('\n')) {
      final matches = regex.allMatches(raw);
      if (matches.isEmpty) continue;
      final text = raw.replaceAll(regex, '').trim();
      for (final m in matches) {
        final minutes = int.parse(m.group(1)!);
        final seconds = int.parse(m.group(2)!);
        final fraction = m.group(3);
        var ms = 0;
        if (fraction != null) {
          ms = int.parse(fraction.padRight(3, '0').substring(0, 3));
        }
        lines.add(LyricLine(
          Duration(minutes: minutes, seconds: seconds, milliseconds: ms),
          text,
        ));
      }
    }
    lines.sort((a, b) => a.time.compareTo(b.time));
    return lines;
  }

  void dispose() => _client.close();
}