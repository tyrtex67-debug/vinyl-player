import 'track_model.dart';

class Playlist {
  final String id;
  final String name;
  final List<Track> tracks;
  final DateTime createdAt;

  Playlist({
    required this.id,
    required this.name,
    required this.tracks,
    required this.createdAt,
  });

  factory Playlist.create(String name) {
    return Playlist(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name,
      tracks: const [],
      createdAt: DateTime.now(),
    );
  }

  Playlist copyWith({
    String? id,
    String? name,
    List<Track>? tracks,
    DateTime? createdAt,
  }) {
    return Playlist(
      id: id ?? this.id,
      name: name ?? this.name,
      tracks: tracks ?? this.tracks,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Playlist addTrack(Track track) {
    if (tracks.any((t) => t.id == track.id)) return this;
    return copyWith(tracks: [...tracks, track]);
  }

  Playlist removeTrack(String trackId) {
    return copyWith(tracks: tracks.where((t) => t.id != trackId).toList());
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'tracks': tracks.map((t) => t.toJson()).toList(),
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory Playlist.fromJson(Map<String, dynamic> json) {
    return Playlist(
      id: json['id'] as String,
      name: json['name'] as String,
      tracks: (json['tracks'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(Track.fromJson)
          .toList(),
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is Playlist && id == other.id;

  @override
  int get hashCode => id.hashCode;
}