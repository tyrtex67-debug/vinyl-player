import 'package:flutter/material.dart';

import 'player_controller.dart';
import 'vinyl_disc_widget.dart';

class FullPlayerScreen extends StatelessWidget {
  const FullPlayerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final player = PlayerScope.of(context);
    final track = player.current;
    if (track == null) {
      return const Scaffold(
        backgroundColor: Color(0xFF0a0a0a),
        body: Center(child: Text('Ничего не играет', style: TextStyle(color: Colors.white70))),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0a0a0a),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: VinylDiscWidget(
                  track: track,
                  isPlaying: player.isPlaying,
                  position: player.position,
                  duration: player.duration,
                  onSeek: player.seek,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                children: [
                  Text(
                    track.title,
                    style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(track.artist, style: const TextStyle(color: Color(0xFFaaaaaa), fontSize: 16)),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  IconButton(
                    icon: Icon(Icons.shuffle, color: player.shuffle ? Colors.white : Colors.white38),
                    onPressed: player.toggleShuffle,
                  ),
                  IconButton(icon: const Icon(Icons.skip_previous, color: Colors.white, size: 36), onPressed: player.hasPrevious ? player.previous : null),
                  Container(
                    width: 64,
                    height: 64,
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    child: IconButton(
                      icon: Icon(player.isPlaying ? Icons.pause : Icons.play_arrow, color: Colors.black, size: 34),
                      onPressed: player.togglePlay,
                    ),
                  ),
                  IconButton(icon: const Icon(Icons.skip_next, color: Colors.white, size: 36), onPressed: player.hasNext ? player.next : null),
                  IconButton(
                    icon: Icon(
                      player.repeat == RepeatMode.one ? Icons.repeat_one : Icons.repeat,
                      color: player.repeat == RepeatMode.off ? Colors.white38 : Colors.white,
                    ),
                    onPressed: player.cycleRepeat,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 34),
          ],
        ),
      ),
    );
  }
}