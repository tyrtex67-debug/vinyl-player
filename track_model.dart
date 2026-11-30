import 'dart:convert';
import 'dart:typed_data';

enum TrackSource { deezer, local }

class Track {
  final String id;
  final String title;
  final String artist;
  final String? album;
  final Duration duration;
  final String? path;        // локальный путь к файлу
  final String? url;         // Deezer preview URL
  final String? coverUrl;    // ссылка на обложку
  final Uint8List? coverBytes; // встроенная обложка из метаданных
  final TrackSource source;
  final DateTime addedAt;
  final bool isFavorite;
  final String? deezerId;

  Track({
    required this.id,
    required this.title,
    required this.artist,
    this.album,
    required this.duration,
    this.path,
    this.url,
    this.coverUrl,
    this.coverBytes,
    required this.source,
    DateTime? addedAt,
    this.isFavorite = false,
    this.deezerId,
  }) : addedAt = addedAt ?? DateTime.now();

  String get displayDuration {
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  bool get hasLocalFile => path != null && path!.isNotEmpty;
  bool get hasCover => coverBytes != null || coverUrl != null;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'artist': artist,
      'album': album,
      'duration': duration.inMilliseconds,
      'path': path,
      'url': url,
      'coverUrl': coverUrl,
      'source': source == TrackSource.deezer ? 'deezer' : 'local',
      'addedAt': addedAt.toIso8601String(),
      'isFavorite': isFavorite ? 1 : 0,
      'deezerId': deezerId,
      'coverBase64': coverBytes != null ? base64Encode(coverBytes!) : null,
    };
  }

  factory Track.fromJson(Map<String, dynamic> json) {
    return Track(
      id: json['id'] as String,
      title: json['title'] as String,
      artist: json['artist'] as String,
      album: json['album'] as String?,
      duration: Duration(milliseconds: (json['duration'] as num).toInt()),
      path: json['path'] as String?,
      url: json['url'] as String?,
      coverUrl: json['coverUrl'] as String?,
      coverBytes: json['coverBase64'] != null
          ? base64Decode(json['coverBase64'] as String)
          : null,
      source: (json['source'] as String) == 'deezer'
          ? TrackSource.deezer
          : TrackSource.local,
      addedAt: json['addedAt'] != null
          ? DateTime.parse(json['addedAt'] as String)
          : null,
      isFavorite: (json['isFavorite'] as int?) == 1,
      deezerId: json['deezerId'] as String?,
    );
  }

  factory Track.fromDeezer(Map<String, dynamic> json) {
    final deezerId = json['id']?.toString() ?? '';
    final albumMap = json['album'] as Map<String, dynamic>?;
    return Track(
      id: 'dz_$deezerId',
      title: json['title'] as String? ?? 'Unknown Title',
      artist: (json['artist'] as Map<String, dynamic>?)?['name'] as String? ??
          'Unknown Artist',
      album: albumMap?['title'] as String?,
      duration: Duration(seconds: (json['duration'] as num?)?.toInt() ?? 0),
      url: json['preview'] as String?,
      coverUrl: albumMap?['cover_medium'] as String? ??
          albumMap?['cover'] as String?,
      source: TrackSource.deezer,
      deezerId: deezerId.isEmpty ? null : deezerId,
    );
  }

  Track copyWith({
    String? id,
    String? title,
    String? artist,
    String? album,
    Duration? duration,
    String? path,
    String? url,
    String? coverUrl,
    Uint8List? coverBytes,
    TrackSource? source,
    DateTime? addedAt,
    bool? isFavorite,
    String? deezerId,
  }) {
    return Track(
      id: id ?? this.id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      duration: duration ?? this.duration,
      path: path ?? this.path,
      url: url ?? this.url,
      coverUrl: coverUrl ?? this.coverUrl,
      coverBytes: coverBytes ?? this.coverBytes,
      source: source ?? this.source,
      addedAt: addedAt ?? this.addedAt,
      isFavorite: isFavorite ?? this.isFavorite,
      deezerId: deezerId ?? this.deezerId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Track && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Track(id: $id, title: $title, artist: $artist, source: $source)';
}