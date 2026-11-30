import 'package:flutter/material.dart';

import 'deezer_service.dart';
import 'library_repository.dart';
import 'link_import_service.dart';
import 'local_music_service.dart';
import 'main_shell.dart';
import 'player_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final player = PlayerController();
  final deezer = DeezerService();
  final repository = await LibraryRepository.create();
  final localMusic = LocalMusicService();
  final linkImport = LinkImportService(deezer: deezer);

  runApp(
    VinylPlayerApp(
      player: player,
      deezer: deezer,
      repository: repository,
      localMusic: localMusic,
      linkImport: linkImport,
    ),
  );
}

class VinylPlayerApp extends StatelessWidget {
  final PlayerController player;
  final DeezerService deezer;
  final LibraryRepository repository;
  final LocalMusicService localMusic;
  final LinkImportService linkImport;

  const VinylPlayerApp({
    super.key,
    required this.player,
    required this.deezer,
    required this.repository,
    required this.localMusic,
    required this.linkImport,
  });

  @override
  Widget build(BuildContext context) {
    return PlayerScope(
      controller: player,
      child: MaterialApp(
        title: 'Vinyl Player',
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark().copyWith(
          scaffoldBackgroundColor: const Color(0xFF0a0a0a),
          colorScheme: ColorScheme.dark(
            primary: const Color(0xFFbb86fc),
            surface: const Color(0xFF0a0a0a),
          ),
          appBarTheme: const AppBarTheme(backgroundColor: Colors.transparent),
        ),
        home: MainShell(
          deezer: deezer,
          repository: repository,
          localMusic: localMusic,
          linkImport: linkImport,
        ),
      ),
    );
  }
}