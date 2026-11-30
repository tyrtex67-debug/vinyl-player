import 'package:flutter/material.dart';

import 'track_model.dart';

/// Обёртка, плавно уводящая текущую пластинку за край экрана
/// и выводящая новую на её место при смене трека.
class AnimatedTrackChange extends StatefulWidget {
  final Widget child;
  final Track? track;
  final Duration duration;

  const AnimatedTrackChange({
    super.key,
    required this.child,
    required this.track,
    this.duration = const Duration(milliseconds: 420),
  });

  @override
  State<AnimatedTrackChange> createState() => _AnimatedTrackChangeState();
}

class _AnimatedTrackChangeState extends State<AnimatedTrackChange>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _slide;
  Track? _shown;

  @override
  void initState() {
    super.initState();
    _shown = widget.track;
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _slide = Tween<Offset>(begin: Offset.zero, end: Offset.zero).animate(_controller);
  }

  @override
  void didUpdateWidget(AnimatedTrackChange oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.track?.id != widget.track?.id) {
      _controller.reset();
      _controller.forward();
      _shown = widget.track;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: widget.duration,
      transitionBuilder: (child, animation) {
        final slideIn = Tween<Offset>(begin: const Offset(1.0, 0.0), end: Offset.zero).animate(
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
        );
        final slideOut = Tween<Offset>(begin: Offset.zero, end: const Offset(-1.0, 0.0)).animate(
          CurvedAnimation(parent: animation, curve: Curves.easeInCubic),
        );
        final isIncoming = child.key == ValueKey(widget.track?.id);
        return SlideTransition(
          position: isIncoming ? slideIn : slideOut,
          child: FadeTransition(opacity: animation, child: child),
        );
      },
      child: KeyedSubtree(
        key: ValueKey(widget.track?.id ?? 'none'),
        child: widget.child,
      ),
    );
  }
}