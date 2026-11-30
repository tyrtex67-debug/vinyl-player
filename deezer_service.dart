import 'dart:convert';
import 'package:http/http.dart' as http;
import 'track_model.dart';

class DeezerException implements Exception {
  final String message;
  final int? code;
  DeezerException(this.message, {this.code});

  @override
  String toString() => 'DeezerException($code): $message';
}

class DeezerService {
  static const String baseUrl = 'https://api.deezer.com';
  final http.Client _client;

  DeezerService({http.Client? client}) : _client = client ?? http.Client();

  Future<Map<String, dynamic>> _getJson(
    String path, {
    Map<String, String>? query,
  }) async {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: query);
    final response = await _client.get(
      uri,
      headers: const {'Accept': 'application/json'},
    );

    if (response.statusCode != 200) {
      throw DeezerException('HTTP ${response.statusCode}',
          code: response.statusCode);
    }

    final dynamic decoded = json.decode(response.body);

    if (decoded is Map<String, dynamic> && decoded['error'] != null) {
      final err = decoded['error'] as Map<String, dynamic>;
      throw DeezerException(
        err['message']?.toString() ?? 'Unknown Deezer error',
        code: (err['code'] as num?)?.toInt(),
      );
    }

    if (decoded is! Map<String, dynamic>) {
      throw DeezerException('Unexpected Deezer response');
    }

    return decoded;
  }

  Future<List<Track>> searchTracks(
    String query, {
    int limit = 25,
    int offset = 0,
  }) async {
    if (query.trim().isEmpty) return [];
    final json = await _getJson(
      '/search/track',
      query: {'q': query, 'limit': '$limit', 'index': '$offset'},
    );
    final data = json['data'] as List? ?? [];
    return data.whereType<Map<String, dynamic>>().map(Track.fromDeezer).toList();
  }

  Future<List<Map<String, dynamic>>> searchAlbums(
    String query, {
    int limit = 25,
    int offset = 0,
  }) async {
    if (query.trim().isEmpty) return [];
    final json = await _getJson(
      '/search/album',
      query: {'q': query, 'limit': '$limit', 'index': '$offset'},
    );
    return (json['data'] as List? ?? []).whereType<Map<String, dynamic>>().toList();
  }

  Future<List<Map<String, dynamic>>> searchArtists(
    String query, {
    int limit = 25,
    int offset = 0,
  }) async {
    if (query.trim().isEmpty) return [];
    final json = await _getJson(
      '/search/artist',
      query: {'q': query, 'limit': '$limit', 'index': '$offset'},
    );
    return (json['data'] as List? ?? []).whereType<Map<String, dynamic>>().toList();
  }

  Future<List<Map<String, dynamic>>> searchPlaylists(
    String query, {
    int limit = 25,
    int offset = 0,
  }) async {
    if (query.trim().isEmpty) return [];
    final json = await _getJson(
      '/search/playlist',
      query: {'q': query, 'limit': '$limit', 'index': '$offset'},
    );
    return (json['data'] as List? ?? []).whereType<Map<String, dynamic>>().toList();
  }

  Future<List<Track>> chartTracks({int limit = 50}) async {
    final json = await _getJson(
      '/chart/0/tracks',
      query: {'limit': '$limit'},
    );
    final data = json['data'] as List? ?? [];
    return data.whereType<Map<String, dynamic>>().map(Track.fromDeezer).toList();
  }

  Future<Map<String, dynamic>> chart({int limit = 25}) async {
    return _getJson('/chart', query: {'limit': '$limit'});
  }

  Future<Track> getTrack(String id) async {
    final json = await _getJson('/track/$id');
    return Track.fromDeezer(json);
  }

  Future<Map<String, dynamic>> getAlbum(String id) async {
    return _getJson('/album/$id');
  }

  Future<List<Track>> getAlbumTracks(String id) async {
    final json = await _getJson('/album/$id');
    final albumTitle = json['title']?.toString();
    final cover = (json['cover_xl'] ??
            json['cover_big'] ??
            json['cover_medium'] ??
            json['cover'])
        ?.toString();
    final tracks = ((json['tracks'] as Map<String, dynamic>?)?['data'] as List? ?? [])
        .whereType<Map<String, dynamic>>();
    return tracks
        .map((m) => Track.fromDeezer(m).copyWith(
              album: albumTitle,
              coverUrl: cover,
            ))
        .toList();
  }

  Future<List<Track>> getArtistTopTracks(String id, {int limit = 20}) async {
    final json = await _getJson(
      '/artist/$id/top',
      query: {'limit': '$limit'},
    );
    final data = json['data'] as List? ?? [];
    return data.whereType<Map<String, dynamic>>().map(Track.fromDeezer).toList();
  }

  Future<Map<String, dynamic>> getPlaylist(String id) async {
    return _getJson('/playlist/$id');
  }

  Future<List<Track>> getPlaylistTracks(String id) async {
    final json = await _getJson('/playlist/$id');
    final data = ((json['tracks'] as Map<String, dynamic>?)?['data'] as List? ?? []);
    return data.whereType<Map<String, dynamic>>().map(Track.fromDeezer).toList();
  }

  Future<List<Track>> getUserFavorites(String id, {int limit = 50}) async {
    final json = await _getJson(
      '/user/$id/tracks',
      query: {'limit': '$limit'},
    );
    final data = json['data'] as List? ?? [];
    return data.whereType<Map<String, dynamic>>().map(Track.fromDeezer).toList();
  }

  Future<List<Map<String, dynamic>>> getUserPlaylists(String id) async {
    final json = await _getJson('/user/$id/playlists');
    return (json['data'] as List? ?? []).whereType<Map<String, dynamic>>().toList();
  }

  Future<List<Track>> findTracksFromMetadata(String query) async {
    final results = await searchTracks(query, limit: 10);
    return results;
  }

  void dispose() {
    _client.close();
  }
}