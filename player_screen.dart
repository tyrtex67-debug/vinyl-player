import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:palette_generator/palette_generator.dart';
import 'track_model.dart';
import 'vinyl_disc_widget.dart';

class PlayerScreen extends StatefulWidget {
  final Track track;
  const PlayerScreen({super.key, required this.track});

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen>
    with SingleTickerProviderStateMixin {
  late final AudioPlayer _audio;
  late final AnimationController _slide;
  Track _current = TrackPlaceholder;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _isPlaying = false;
  bool _loading = false;
  PaletteColor? _palette;
  int _sign = -1;

  static Track get TrackPlaceholder => Track(
        id: 'placeholder',
        title: '—',
        artist: '—',
        duration: Duration.zero,
        source: TrackSource.local,
      );

  @override
  void initState() {
    super.initState();
    _audio = AudioPlayer();
    _slide = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _current = widget.track;
    _bindStreams();
    _loadTrack(_current);
  }

  void _bindStreams() {
    _audio.positionStream.listen((p) {
      if (mounted) setState(() => _position = p);
    });
    _audio.durationStream.listen((d) {
      if (mounted) setState(() => _duration = d ?? Duration.zero);
    });
    _audio.playbackStateStream.listen((s) {
      if (mounted) setState(() => _isPlaying = s.playing);
    });
  }

  Future<void> _loadTrack(Track track) async {
    setState(() {
      _current = track;
      _loading = true;
      _palette = null;
    });

    await _buildPalette(track);

    try {
      if (track.source == TrackSource.local && track.path != null) {
        await _audio.setAudioSource(AudioSource.file(track.path!));
      } else if (track.url != null) {
        await _audio.setAudioSource(AudioSource.uri(Uri.parse(track.url!)));
      } else {
        throw Exception('Нет источника аудио для трека');
      }
      await _audio.play();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка загрузки трека: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _buildPalette(Track track) async {
    if (track.coverBytes == null && track.coverUrl == null) return;
    final provider = track.coverBytes != null
        ? MemoryImage(track.coverBytes!)
        : NetworkImage(track.coverUrl!);
    final generator = await PaletteGenerator.fromImageProvider(
      provider,
      size: const Size(80, 80),
    );
    if (mounted) setState(() => _palette = generator.dominantColor);
  }

  Future<void> _changeTrack(bool next) async {
    _sign = next ? -1 : 1;
    await _slide.forward();
    _sign = -_sign;
    await _loadTrack(_current);
    if (mounted) {
      _slide.value = 1.0;
      await _slide.reverse();
    }
  }

  void _togglePlay() {
    _isPlaying ? _audio.pause() : _audio.play();
  }

  void _toggleFavorite() {
    setState(() {
      _current = _current.copyWith(isFavorite: !_current.isFavorite);
    });
  }

  Color _accent() => _palette?.color ?? const Color(0xFFbb86fc);
  Color _bg() => _palette?.color ?? const Color(0xFF121212);

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Widget _coverThumb() {
    final size = 52.0;
    if (_current.coverBytes != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.memory(_current.coverBytes!,
            width: size, height: size, fit: BoxFit.cover),
      );
    }
    if (_current.coverUrl != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.network(_current.coverUrl!,
            width: size, height: size, fit: BoxFit.cover),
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
      child: const Center(
        child: Icon(Icons.music_note, color: Color(0xFF444444), size: 24),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = _accent();
    final base = _bg();

    return Scaffold(
      backgroundColor: const Color(0xFF0a0a0a),
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: AnimatedBuilder(
        animation: _slide,
        builder: (context, child) {
          return Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  base.withOpacity(0.6),
                  base.withOpacity(0.2),
                  const Color(0xFF0a0a0a),
                ],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: Center(
                      child: VinylDiscWidget(
                        track: _current,
                        isPlaying: _isPlaying,
                        position: _position,
                        duration: _duration,
                        onSeek: _audio.seek,
                        slideOffset: Offset(_sign * 360.0 * _slide.value, 0.0),
                      ),
                    ),
                  ),
                  _ControlPanel(
                    accent: accent,
                    current: _current,
                    position: _position,
                    duration: _duration,
                    onSeek: _audio.seek,
                    onTogglePlay: _togglePlay,
                    onPrevious: () => _changeTrack(false),
                    onNext: () => _changeTrack(true),
                    onFavorite: _toggleFavorite,
                    isPlaying: _isPlaying,
                    isFavorite: _current.isFavorite,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _audio.dispose();
    _slide.dispose();
    super.dispose();
  }
}

class _ControlPanel extends StatelessWidget {
  final Color accent;
  final Track current;
  final Duration position;
  final Duration duration;
  final ValueChanged<Duration> onSeek;
  final VoidCallback onTogglePlay;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onFavorite;
  final bool isPlaying;
  final bool isFavorite;

  const _ControlPanel({
    required this.accent,
    required this.current,
    required this.position,
    required this.duration,
    required this.onSeek,
    required this.onTogglePlay,
    required this.onPrevious,
    required this.onNext,
    required this.onFavorite,
    required this.isPlaying,
    required this.isFavorite,
  });

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final total = duration.inMilliseconds > 0
        ? position.inMilliseconds / duration.inMilliseconds
        : 0.0;

    return Container(
      height: 218,
      margin: const EdgeInsets.fromLTRB(24, 0, 24, 34),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(34),
        color: Colors.white.withOpacity(0.06),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(34),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Column(
            children: [
              ListTile(
                contentPadding: const EdgeInsets.fromLTRB(20, 12, 16, 0),
                leading: _coverThumb(),
                title: Text(
                  current.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  current.artist,
                  style: const TextStyle(
                    color: Color(0xFFaaaaaa),
                    fontSize: 14,
                  ),
                ),
                trailing: IconButton(
                  icon: Icon(
                    isFavorite ? Icons.favorite : Icons.favorite_border,
                    color: isFavorite ? Colors.pinkAccent : Colors.white70,
                  ),
                  onPressed: onFavorite,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Row(
                  children: [
                    Text(
                      _fmt(position),
                      style: const TextStyle(
                        color: Color(0xFF888888),
                        fontSize: 13,
                      ),
                    ),
                    Expanded(
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          activeTrackColor: accent,
                          inactiveTrackColor: Colors.white.withOpacity(0.18),
                          thumbColor: accent,
                          overlayColor: accent.withOpacity(0.25),
                        ),
                        child: Slider(
                          value: total.clamp(0.0, 1.0),
                          onChanged: (v) {
                            final ms = (v * duration.inMilliseconds).round();
                            onSeek(Duration(milliseconds: ms));
                          },
                        ),
                      ),
                    ),
                    Text(
                      _fmt(duration),
                      style: const TextStyle(
                        color: Color(0xFF888888),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.skip_previous,
                        color: Colors.white, size: 34),
                    onPressed: onPrevious,
                    splashRadius: 24,
                  ),
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: accent.withOpacity(0.92),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: accent.withOpacity(0.5),
                          blurRadius: 20,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: IconButton(
                      icon: Icon(
                        isPlaying ? Icons.pause : Icons.play_arrow,
                        color: Colors.black,
                        size: 30,
                      ),
                      onPressed: onTogglePlay,
                      splashRadius: 24,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.skip_next,
                        color: Colors.white, size: 34),
                    onPressed: onNext,
                    splashRadius: 24,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _coverThumb() {
    final size = 52.0;
    if (current.coverBytes != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.memory(current.coverBytes!,
            width: size, height: size, fit: BoxFit.cover),
      );
    }
    if (current.coverUrl != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.network(current.coverUrl!,
            width: size, height: size, fit: BoxFit.cover),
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
      child: const Center(
        child: Icon(Icons.music_note, color: Color(0xFF444444), size: 24),
      ),
    );
  }
}