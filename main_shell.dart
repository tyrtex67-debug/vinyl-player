import 'package:flutter/material.dart';

import 'deezer_service.dart';
import 'home_screen.dart';
import 'library_repository.dart';
import 'library_screen.dart';
import 'link_import_service.dart';
import 'local_music_service.dart';
import 'mini_player.dart';
import 'search_screen.dart';

class MainShell extends StatefulWidget {
  final DeezerService deezer;
  final LibraryRepository repository;
  final LocalMusicService localMusic;
  final LinkImportService linkImport;

  const MainShell({
    super.key,
    required this.deezer,
    required this.repository,
    required this.localMusic,
    required this.linkImport,
  });

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;
  List _downloadedSnapshot = const [];

  @override
  void initState() {
    super.initState();
    _downloadedSnapshot = widget.repository.getDownloaded();
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeScreen(deezer: widget.deezer),
      SearchScreen(
        deezer: widget.deezer,
        localTracks: widget.repository.getDownloaded(),
      ),
      LibraryScreen(
        repository: widget.repository,
        localMusic: widget.localMusic,
        linkImport: widget.linkImport,
      ),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF0a0a0a),
      body: IndexedStack(index: _tab, children: screens),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const MiniPlayer(),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF0f0f0f),
              border: Border(top: BorderSide(color: Colors.white.withOpacity(0.06))),
            ),
            child: NavigationBar(
              backgroundColor: Colors.transparent,
              indicatorColor: Colors.white.withOpacity(0.12),
              selectedIndex: _tab,
              onDestinationSelected: (i) => setState(() => _tab = i),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home),
                  label: 'Главная',
                ),
                NavigationDestination(
                  icon: Icon(Icons.search_outlined),
                  selectedIcon: Icon(Icons.search),
                  label: 'Поиск',
                ),
                NavigationDestination(
                  icon: Icon(Icons.library_music_outlined),
                  selectedIcon: Icon(Icons.library_music),
                  label: 'Медиатека',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}