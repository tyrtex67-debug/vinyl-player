import 'dart:io';
import 'dart:typed_data';

import 'package:audiotags/audiotags.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

import 'track_model.dart';

class LocalMusicService {
  static const List<String> audioExtensions = [
    '.mp3',
    '.wav',
    '.flac',
    '.m4a',
    '.aac',
    '.ogg',
  ];

  Future<bool> ensureAudioPermission() async {
    if (Platform.isAndroid) {
      final audio = await Permission.audio.request();
      if (audio.isGranted) return true;
      final storage = await Permission.storage.request();
      return storage.isGranted || audio.isGranted;
    }
    if (Platform.isIOS) {
      return true;
    }
    return true;
  }

  Future<Directory> libraryDirectory() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, 'library'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<List<Track>> pickAndImportAudio() async {
    final hasPermission = await ensureAudioPermission();
    if (!hasPermission) return [];

    final result = await FilePicker.platform.pickFiles(
      type: FileType.audio,
      allowMultiple: true,
      withData: true,
    );

    if (result == null || result.files.isEmpty) return [];

    final imported = <Track>[];
    for (final file in result.files) {
      try {
        final sourcePath = await _materialize(file);
        final track = await importFile(sourcePath);
        imported.add(track);
      } catch (_) {
        continue;
      }
    }
    return imported;
  }

  Future<Track> importFile(String sourcePath) async {
    String title = p.basenameWithoutExtension(sourcePath);
    String artist = 'Unknown Artist';
    String? album;
    Uint8List? coverBytes;

    try {
      final tag = await AudioTags.read(sourcePath);
      if (tag != null) {
        if (tag.title != null && tag.title!.trim().isNotEmpty) {
          title = tag.title!.trim();
        }
        if (tag.trackArtist != null && tag.trackArtist!.trim().isNotEmpty) {
          artist = tag.trackArtist!.trim();
        }
        if (tag.album != null && tag.album!.trim().isNotEmpty) {
          album = tag.album!.trim();
        }
        if (tag.pictures.isNotEmpty) {
          coverBytes = tag.pictures.first.bytes;
        }
      }
    } catch (_) {}

    final destDir = await libraryDirectory();
    final extension = p.extension(sourcePath).toLowerCase();
    final safeName = _safeFileName('${artist}_$title');
    var destPath = p.join(destDir.path, '$safeName$extension');
    if (p.normalize(destPath) != p.normalize(sourcePath)) {
      destPath = await _nonCollidingPath(destPath);
      await File(sourcePath).copy(destPath);
    }

    return Track(
      id: 'local_${_safeFileName(destPath)}',
      title: title,
      artist: artist,
      album: album,
      duration: Duration.zero,
      path: destPath,
      coverBytes: coverBytes,
      source: TrackSource.local,
    );
  }

  Future<List<Track>> scanLibrary() async {
    final dir = await libraryDirectory();
    if (!await dir.exists()) return [];

    final files = dir
        .listSync()
        .whereType<File>()
        .where((f) => audioExtensions.contains(p.extension(f.path).toLowerCase()))
        .toList();

    final tracks = <Track>[];
    for (final file in files) {
      final track = await readTrackFromFile(file.path);
      if (track != null) tracks.add(track);
    }
    tracks.sort((a, b) => a.title.compareTo(b.title));
    return tracks;
  }

  Future<Track?> readTrackFromFile(String path) async {
    if (!File(path).existsSync()) return null;
    if (!audioExtensions.contains(p.extension(path).toLowerCase())) return null;

    String title = p.basenameWithoutExtension(path);
    String artist = 'Unknown Artist';
    String? album;
    Uint8List? coverBytes;

    try {
      final tag = await AudioTags.read(path);
      if (tag != null) {
        if (tag.title != null && tag.title!.trim().isNotEmpty) {
          title = tag.title!.trim();
        }
        if (tag.trackArtist != null && tag.trackArtist!.trim().isNotEmpty) {
          artist = tag.trackArtist!.trim();
        }
        if (tag.album != null && tag.album!.trim().isNotEmpty) {
          album = tag.album!.trim();
        }
        if (tag.pictures.isNotEmpty) {
          coverBytes = tag.pictures.first.bytes;
        }
      }
    } catch (_) {}

    return Track(
      id: 'local_${_safeFileName(path)}',
      title: title,
      artist: artist,
      album: album,
      duration: Duration.zero,
      path: path,
      coverBytes: coverBytes,
      source: TrackSource.local,
    );
  }

  Future<String> _materialize(PlatformFile file) async {
    final path = file.path;
    if (path != null && await File(path).exists()) {
      return path;
    }
    final bytes = file.bytes;
    if (bytes != null) {
      final temp = await getTemporaryDirectory();
      final tmp = File(p.join(temp.path, file.name));
      await tmp.writeAsBytes(bytes, flush: true);
      return tmp.path;
    }
    throw StateError('Unable to access file ${file.name}');
  }

  Future<String> _nonCollidingPath(String path) async {
    var candidate = path;
    var counter = 1;
    while (await File(candidate).exists()) {
      final dir = p.dirname(path);
      final base = p.basenameWithoutExtension(path);
      final ext = p.extension(path);
      candidate = p.join(dir, '$base($counter)$ext');
      counter++;
    }
    return candidate;
  }

  String _safeFileName(String input) {
    final cleaned = input
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return cleaned.isEmpty ? 'track' : cleaned;
  }
}