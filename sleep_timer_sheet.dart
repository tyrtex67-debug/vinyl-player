import 'package:flutter/material.dart';

import 'sleep_timer_controller.dart';

class SleepTimerSheet extends StatelessWidget {
  final SleepTimerController controller;
  const SleepTimerSheet({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final remaining = controller.remaining;
        return SafeArea(
          child: Container(
            color: const Color(0xFF0f0f0f),
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Таймер сна', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 16),
                if (controller.isActive)
                  Text(
                    controller.endOfTrack
                        ? 'Остановка после трека'
                        : 'Осталось: ${_fmt(remaining ?? Duration.zero)}',
                    style: const TextStyle(color: Colors.white70),
                  ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: [
                    _chip('5 мин', () => controller.start(const Duration(minutes: 5))),
                    _chip('10 мин', () => controller.start(const Duration(minutes: 10))),
                    _chip('15 мин', () => controller.start(const Duration(minutes: 15))),
                    _chip('30 мин', () => controller.start(const Duration(minutes: 30))),
                    _chip('45 мин', () => controller.start(const Duration(minutes: 45))),
                    _chip('1 час', () => controller.start(const Duration(hours: 1))),
                    _chip('После трека', controller.startEndOfTrack),
                  ],
                ),
                const SizedBox(height: 16),
                if (controller.isActive)
                  TextButton(
                    onPressed: controller.cancel,
                    child: const Text('Отменить таймер'),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _chip(String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withOpacity(0.1)),
        ),
        child: Text(label, style: const TextStyle(color: Colors.white)),
      ),
    );
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}