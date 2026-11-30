import 'package:http/http.dart' as http;

import 'deezer_service.dart';
import 'track_model.dart';

enum MusicPlatform { deezer, spotify, yandex, appleMusic, unknown }

class LinkImportException implements Exception {
  final String message;
  LinkImportException(this.message);

  @override
  String toString() => 'LinkImportException: $message';
}

class LinkImportService {
  final DeezerService _deezer;
  final http.Client _client;

  LinkImportService({DeezerService? deezer, http.Client? client})
      : _deezer = deezer ?? DeezerService(),
        _client = client ?? http.Client();

  MusicPlatform detectPlatform(String rawUrl) {
    final host = Uri.tryParse(rawUrl.trim())?.host.toLowerCase() ?? '';
    if (host.contains('deezer.com')) return MusicPlatform.deezer;
    if (host.contains('spotify.com')) return MusicPlatform.spotify;
    if (host.contains('music.yandex.') || host.contains('yandex.')) {
      return MusicPlatform.yandex;
    }
    if (host.contains('music.apple.com') || host.contains('itunes.apple.com')) {
      return MusicPlatform.appleMusic;
    }
    return MusicPlatform.unknown;
  }

  Future<List<Track>> importFromLink(String rawUrl) async {
    final url = rawUrl.trim();
    if (url.isEmpty) throw LinkImportException('Пустая ссылка');

    final uri = Uri.tryParse(url);
    if (uri == null || uri.host.isEmpty) {
      throw LinkImportException('Некорректная ссылка');
    }

    switch (detectPlatform(url)) {
      case MusicPlatform.deezer:
        return _importDeezer(uri);
      case MusicPlatform.spotify:
        return _importViaMetadata(uri, platform: MusicPlatform.spotify);
      case MusicPlatform.yandex:
        return _importViaMetadata(uri, platform: MusicPlatform.yandex);
      case MusicPlatform.appleMusic:
        return _importViaMetadata(uri, platform: MusicPlatform.appleMusic);
      case MusicPlatform.unknown:
        throw LinkImportException(
          'Неизвестная платформа. Поддерживаются Deezer, Spotify, Яндекс Музыка и Apple Music.',
        );
    }
  }

  Future<List<Track>> _importDeezer(Uri uri) async {
    var segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    if (segments.isNotEmpty && segments.first.length == 2) {
      segments = segments.sublist(1);
    }
    if (segments.isEmpty) throw LinkImportException('Не удалось разобрать Deezer-ссылку');

    var type = segments.first;
    String? id;

    if (type == 'profile') {
      type = 'user';
      id = segments.length > 1 ? segments[1] : null;
    } else {
      id = segments.length > 1 ? segments[1] : null;
    }

    if (id == null || id.isEmpty) {
      throw LinkImportException('В ссылке нет идентификатора');
    }

    final trailing = segments.length > 2 ? segments.sublist(2) : const <String>[];

    switch (type) {
      case 'track':
        return [await _deezer.getTrack(id)];
      case 'album':
        return _deezer.getAlbumTracks(id);
      case 'playlist':
        return _deezer.getPlaylistTracks(id);
      case 'artist':
        return _deezer.getArtistTopTracks(id);
      case 'user':
        if (trailing.contains('tracks')) {
          return _deezer.getUserFavorites(id);
        }
        final playlists = await _deezer.getUserPlaylists(id);
        final result = <Track>[];
        for (final playlist in playlists) {
          final playlistId = playlist['id']?.toString();
          if (playlistId != null) {
            result.addAll(await _deezer.getPlaylistTracks(playlistId));
          }
        }
        return result;
      default:
        throw LinkImportException('Неподдерживаемый тип Deezer-ссылки: $type');
    }
  }

  Future<List<Track>> _importViaMetadata(
    Uri uri, {
    required MusicPlatform platform,
  }) async {
    final query = await _buildQuery(uri);
    if (query.trim().isEmpty) {
      throw LinkImportException('Не удалось извлечь метаданные из ссылки');
    }
    final results = await _deezer.findTracksFromMetadata(query);
    if (results.isEmpty) {
      throw LinkImportException('Треки не найдены через Deezer API');
    }
    return results;
  }

  Future<String> _buildQuery(Uri uri) async {
    final slug = _slugQuery(uri);
    var html = '';
    try {
      final response = await _client.get(
        uri,
        headers: const {
          'User-Agent':
              'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
          'Accept-Language': 'en-US,en;q=0.9',
        },
      );
      if (response.statusCode == 200) html = response.body;
    } catch (_) {}

    final title = _firstMatch(html, RegExp(r'<title>(.*?)</title>', caseSensitive: false));
    final ogTitle = _metaContent(html, 'og:title');
    final ogDescription = _metaContent(html, 'og:description');
    final description = _metaContent(html, 'description');

    final parts = <String>[
      ogTitle ?? title ?? '',
      ogDescription ?? description ?? '',
      slug,
    ].where((e) => e.trim().isNotEmpty).toList();

    var combined = _cleanMetadata(parts.join(' '));
    if (combined.trim().isEmpty) combined = _cleanMetadata(slug);
    return combined;
  }

  String _slugQuery(Uri uri) {
    const reserved = {
      'track', 'album', 'artist', 'playlist', 'user', 'profile',
      'spotify', 'apple', 'music', 'yandex', 'deezer', 'com', 'www',
    };
    final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    for (final segment in segments.reversed) {
      if (segment.contains('.')) continue;
      final cleaned = segment.replaceAll('-', ' ').replaceAll('_', ' ').trim();
      if (cleaned.isEmpty) continue;
      if (reserved.contains(cleaned.toLowerCase())) continue;
      if (RegExp(r'^[0-9a-f]{8,}$', caseSensitive: false).hasMatch(cleaned)) {
        continue;
      }
      return cleaned;
    }
    return '';
  }

  String? _firstMatch(String input, RegExp regex) {
    final match = regex.firstMatch(input);
    if (match == null) return null;
    return match.group(1)?.trim();
  }

  String? _metaContent(String html, String property) {
    final patterns = <RegExp>[
      RegExp('<meta[^>]+property=["\']$property["\'][^>]+content=["\'](.*?)["\']',
          caseSensitive: false),
      RegExp('<meta[^>]+name=["\']$property["\'][^>]+content=["\'](.*?)["\']',
          caseSensitive: false),
      RegExp('<meta[^>]+content=["\'](.*?)["\'][^>]+property=["\']$property["\']',
          caseSensitive: false),
      RegExp('<meta[^>]+content=["\'](.*?)["\'][^>]+name=["\']$property["\']',
          caseSensitive: false),
    ];
    for (final pattern in patterns) {
      final match = pattern.firstMatch(html);
      if (match != null) return match.group(1)?.trim();
    }
    return null;
  }

  String _cleanMetadata(String input) {
    var result = input;
    final noise = [
      'Spotify',
      'Apple Music',
      'Яндекс Музыка',
      'Yandex Music',
      'Yandex.Music',
      'Deezer',
      'Listen on',
      'Play on',
      'by',
      '|',
      '·',
      '—',
      '-',
    ];
    for (final word in noise) {
      result = result.replaceAll(word, ' ');
    }
    result = result.replaceAll(RegExp(r'\s+'), ' ').trim();
    return result;
  }

  void dispose() {
    _client.close();
    _deezer.dispose();
  }
}