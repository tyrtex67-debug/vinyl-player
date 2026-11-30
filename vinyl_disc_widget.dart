import 'dart:ui';
import 'dart:math';
import 'package:flutter/material.dart';
import 'track_model.dart';

/// Виниловая пластинка: вращение, радиальный шкалированный прогресс,
/// жесты перемотки через atan2 и выход/вход при смене трека.
class VinylDiscWidget extends StatefulWidget {
  final Track track;
  final bool isPlaying;
  final Duration position;
  final Duration duration;
  final ValueChanged<Duration> onSeek;
  final double size;
  final Offset slideOffset;

  const VinylDiscWidget({
    super.key,
    required this.track,
    required this.isPlaying,
    required this.position,
    required this.duration,
    required this.onSeek,
    this.size = 280.0,
    this.slideOffset = Offset.zero,
  });

  @override
  State<VinylDiscWidget> createState() => _VinylDiscWidgetState();
}

class _VinylDiscWidgetState extends State<VinylDiscWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _spin;
  double _spinAngle = 0.0;
  double _dragAngle = 0.0;
  double _lastTouchAngle = 0.0;
  Duration _dragStartPosition = Duration.zero;
  bool _dragging = false;

  static const double _revolveSeconds = 6.0;

  @override
  void initState() {
    super.initState();
    _spin = AnimationController(vsync: this, duration: Duration.zero)
      ..addListener(() {
        if (!_dragging) {
          _spinAngle = (_spin.value * 2 * pi) % (2 * pi);
        }
        setState(() {});
      });
    _applyPlayback(widget.isPlaying);
  }

  void _applyPlayback(bool playing) {
    if (playing) {
      _spin.repeat(period: Duration(seconds: _revolveSeconds.toInt()));
    } else {
      _spin.stop();
      _spinAngle = 0.0;
    }
  }

  @override
  void didUpdateWidget(VinylDiscWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isPlaying != widget.isPlaying) {
      _applyPlayback(widget.isPlaying);
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  double _touchAngle(Offset center, Offset p) {
    return atan2(p.dy - center.dy, p.dx - center.dx);
  }

  double _wrap(double a) {
    while (a < -pi) a += 2 * pi;
    while (a > pi) a -= 2 * pi;
    return a;
  }

  void _onPanStart(DragStartDetails details) {
    _dragging = true;
    _spin.stop();
    final center = Offset(widget.size / 2, widget.size / 2);
    _dragStartPosition = widget.position;
    _lastTouchAngle = _touchAngle(center, details.localPosition);
    _dragAngle = 0.0;
    setState(() {});
  }

  void _onPanUpdate(DragUpdateDetails details) {
    final center = Offset(widget.size / 2, widget.size / 2);
    final angle = _touchAngle(center, details.localPosition);
    final delta = _wrap(angle - _lastTouchAngle);
    _dragAngle += delta;
    _lastTouchAngle = angle;

    final totalMs = widget.duration.inMilliseconds;
    if (totalMs <= 0) return;
    final shiftMs = (_dragAngle / (2 * pi)) * totalMs;
    final targetMs = (_dragStartPosition.inMilliseconds + shiftMs).round();
    final clampedMs = targetMs.clamp(0, totalMs);
    widget.onSeek(Duration(milliseconds: clampedMs));
    setState(() {});
  }

  void _onPanEnd(DragEndDetails details) {
    _dragging = false;
    _applyPlayback(widget.isPlaying);
    setState(() {});
  }

  double _progress() {
    final total = widget.duration.inMilliseconds;
    if (total <= 0) return 0.0;
    return (widget.position.inMilliseconds / total).clamp(0.0, 1.0);
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final totalAngle = _spinAngle + _dragAngle;
    final progress = _progress();

    return Transform.translate(
      offset: widget.slideOffset,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onPanStart: _onPanStart,
            onPanUpdate: _onPanUpdate,
            onPanEnd: _onPanEnd,
            child: SizedBox(
              width: widget.size,
              height: widget.size,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(
                    size: Size.square(widget.size),
                    painter: _VinylRingPainter(progress),
                  ),
                  Transform.rotate(
                    angle: totalAngle,
                    child: _DiscArt(track: widget.track, size: widget.size * 0.82),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _fmt(widget.position),
                style: const TextStyle(
                  color: Color(0xFF888888),
                  fontSize: 13,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _fmt(widget.duration),
                style: const TextStyle(
                  color: Color(0xFF666666),
                  fontSize: 13,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _VinylRingPainter extends CustomPainter {
  final double progress;
  _VinylRingPainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) * 0.94;

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..color = Colors.white.withOpacity(0.12);
    canvas.drawCircle(center, radius, trackPaint);

    final progressPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..shader = SweepGradient(
        colors: const [Color(0xFFbb86fc), Color(0xFF03dac6)],
        startAngle: -pi / 2,
        endAngle: -pi / 2 + 2 * pi,
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2,
      2 * pi * progress.clamp(0.0, 1.0),
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _VinylRingPainter old) => old.progress != progress;
}

class _DiscArt extends StatelessWidget {
  final Track track;
  final double size;
  const _DiscArt({required this.track, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.7),
            blurRadius: 30,
            spreadRadius: 4,
          ),
        ],
      ),
      child: ClipOval(
        child: track.coverBytes != null
            ? Image.memory(track.coverBytes!, fit: BoxFit.cover)
            : (track.coverUrl != null
                ? Image.network(track.coverUrl!, fit: BoxFit.cover)
                : _vinylLabel()),
      ),
    );
  }

  Widget _vinylLabel() {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFF1a1a1a),
        border: Border.all(color: const Color(0xFF333333), width: 2),
      ),
      child: const Center(
        child: Icon(Icons.music_note, color: Color(0xFF444444), size: 44),
      ),
    );
  }
}