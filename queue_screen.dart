import 'package:flutter/material.dart';

import 'player_controller.dart';
import 'track_model.dart';

class QueueScreen extends StatelessWidget {
  const QueueScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final player = PlayerScope.of(context);
    final queue = player.queue;
    final currentIndex = player.index;

    return Scaffold(
      backgroundColor: const Color(0xFF0a0a0a),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text('Очередь', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
        actions: [
          IconButton(
            icon: Icon(Icons.shuffle, color: player.shuffle ? Colors.white : Colors.white38),
            onPressed: player.toggleShuffle,
          ),
          IconButton(
            icon: Icon(
              player.repeat == RepeatMode.one ? Icons.repeat_one : Icons.repeat,
              color: player.repeat == RepeatMode.off ? Colors.white38 : Colors.white,
            ),
            onPressed: player.cycleRepeat,
          ),
        ],
      ),
      body: queue.isEmpty
          ? const Center(child: Text('Очередь пуста', style: TextStyle(color: Colors.white54)))
          : ReorderableListView.builder(
              padding: const EdgeInsets.only(bottom: 120),
              itemCount: queue.length,
              onReorder: (oldIndex, newIndex) {
                // PlayerController уже держит упорядоченный список;
                // пересоздаём очередь с сохранением текущего трека.
                final items = List<Track>.of(queue);
                if (newIndex > oldIndex) newIndex -= 1;
                final moved = items.removeAt(oldIndex);
                items.insert(newIndex, moved);
                final current = player.current;
                final newIndexCurrent = current != null ? items.indexWhere((t) => t.id == current.id) : 0;
                player.setQueue(items, startIndex: newIndexCurrent.clamp(0, items.length - 1), autoPlay: player.isPlaying);
              },
              itemBuilder: (context, i) {
                final track = queue[i];
                final isCurrent = i == currentIndex;
                return Dismissible(
                  key: ValueKey('${track.id}_$i'),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    color: Colors.redAccent,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 24),
                    child: const Icon(Icons.delete, color: Colors.white),
                  ),
                  onDismissed: (_) {
                    // Удаление из очереди: пересоздаём список без этого трека.
                    final items = List<Track>.of(queue)..removeAt(i);
                    if (items.isEmpty) return;
                    final current = player.current;
                    var newIndex = current != null ? items.indexWhere((t) => t.id == current.id) : 0;
                    if (newIndex < 0) newIndex = 0;
                    player.setQueue(items, startIndex: newIndex, autoPlay: player.isPlaying);
                  },
                  child: ListTile(
                    leading: _art(track),
                    title: Text(
                      track.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isCurrent ? Colors.white : Colors.white70,
                        fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w400,
                      ),
                    ),
                    subtitle: Text(
                      track.artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Color(0xFFaaaaaa)),
                    ),
                    trailing: isCurrent
                        ? const Icon(Icons.equalizer, color: Colors.white)
                        : const Icon(Icons.drag_handle, color: Colors.white38),
                    selected: isCurrent,
                    selectedTileColor: Colors.white.withOpacity(0.06),
                    onTap: () {
                      // Перезапуск очереди с выбранного трека.
                      player.setQueue(queue, startIndex: i, autoPlay: true);
                    },
                  ),
                );
              },
            ),
    );
  }

  Widget _art(Track track) {
    const size = 48.0;
    if (track.coverBytes != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.memory(track.coverBytes!, width: size, height: size, fit: BoxFit.cover),
      );
    }
    if (track.coverUrl != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.network(track.coverUrl!, width: size, height: size, fit: BoxFit.cover),
      );
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF1a1a1a),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF333333)),
      ),
      child: const Center(child: Icon(Icons.music_note, color: Color(0xFF444444))),
    );
  }
}