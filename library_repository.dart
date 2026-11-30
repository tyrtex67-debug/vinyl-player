import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'playlist_model.dart';
import 'track_model.dart';

class LibraryRepository {
  static const String _favoritesKey = 'favorites_tracks';
  static const String _downloadedKey = 'downloaded_tracks';
  static const String _playlistsKey = 'my_playlists';

  final SharedPreferences _prefs;

  LibraryRepository(this._prefs);

  static Future<LibraryRepository> create() async {
    final prefs = await SharedPreferences.getInstance();
    return LibraryRepository(prefs);
  }

  // ---- Избранное ----

  List<Track> getFavorites() => _readTrackList(_favoritesKey);

  bool isFavorite(String trackId) =>
      getFavorites().any((t) => t.id == trackId);

  Future<void> toggleFavorite(Track track) async {
    final list = getFavorites();
    final index = list.indexWhere((t) => t.id == track.id);
    if (index >= 0) {
      list.removeAt(index);
    } else {
      list.insert(0, track);
    }
    await _writeTrackList(_favoritesKey, list);
  }

  // ---- Загруженные треки ----

  List<Track> getDownloaded() => _readTrackList(_downloadedKey);

  Future<void> addDownloaded(Track track) async {
    final list = getDownloaded();
    list.removeWhere((t) => t.id == track.id);
    list.insert(0, track);
    await _writeTrackList(_downloadedKey, list);
  }

  Future<void> addAllDownloaded(List<Track> tracks) async {
    final list = getDownloaded();
    for (final track in tracks) {
      list.removeWhere((t) => t.id == track.id);
      list.insert(0, track);
    }
    await _writeTrackList(_downloadedKey, list);
  }

  Future<void> removeDownloaded(String trackId) async {
    final list = getDownloaded()..removeWhere((t) => t.id == trackId);
    await _writeTrackList(_downloadedKey, list);
  }

  // ---- Плейлисты ----

  List<Playlist> getPlaylists() {
    final raw = _prefs.getString(_playlistsKey);
    if (raw == null || raw.isEmpty) return [];
    final list = json.decode(raw) as List? ?? [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(Playlist.fromJson)
        .toList();
  }

  Future<Playlist> createPlaylist(String name) async {
    final playlist = Playlist.create(name);
    final list = getPlaylists()..add(playlist);
    await _writePlaylists(list);
    return playlist;
  }

  Future<void> savePlaylist(Playlist playlist) async {
    final list = getPlaylists();
    final index = list.indexWhere((p) => p.id == playlist.id);
    if (index >= 0) {
      list[index] = playlist;
    } else {
      list.add(playlist);
    }
    await _writePlaylists(list);
  }

  Future<void> deletePlaylist(String playlistId) async {
    final list = getPlaylists()..removeWhere((p) => p.id == playlistId);
    await _writePlaylists(list);
  }

  Future<void> addTrackToPlaylist(String playlistId, Track track) async {
    final list = getPlaylists();
    final index = list.indexWhere((p) => p.id == playlistId);
    if (index < 0) return;
    list[index] = list[index].addTrack(track);
    await _writePlaylists(list);
  }

  Future<void> removeTrackFromPlaylist(
    String playlistId,
    String trackId,
  ) async {
    final list = getPlaylists();
    final index = list.indexWhere((p) => p.id == playlistId);
    if (index < 0) return;
    list[index] = list[index].removeTrack(trackId);
    await _writePlaylists(list);
  }

  // ---- helpers ----

  List<Track> _readTrackList(String key) {
    final raw = _prefs.getString(key);
    if (raw == null || raw.isEmpty) return [];
    final list = json.decode(raw) as List? ?? [];
    return list.whereType<Map<String, dynamic>>().map(Track.fromJson).toList();
  }

  Future<void> _writeTrackList(String key, List<Track> list) async {
    final jsonList = list.map((t) => t.toJson()).toList();
    await _prefs.setString(key, json.encode(jsonList));
  }

  Future<void> _writePlaylists(List<Playlist> list) async {
    await _prefs.setString(
      _playlistsKey,
      json.encode(list.map((p) => p.toJson()).toList()),
    );
  }
}