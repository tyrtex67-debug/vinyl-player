import 'package:flutter/material.dart';

import 'equalizer_service.dart';

class EqualizerScreen extends StatefulWidget {
  final EqualizerService equalizer;
  const EqualizerScreen({super.key, required this.equalizer});

  @override
  State<EqualizerScreen> createState() => _EqualizerScreenState();
}

class _EqualizerScreenState extends State<EqualizerScreen> {
  @override
  void initState() {
    super.initState();
    widget.equalizer.load();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.equalizer,
      builder: (context, _) {
        final eq = widget.equalizer;
        return Scaffold(
          backgroundColor: const Color(0xFF0a0a0a),
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            iconTheme: const IconThemeData(color: Colors.white),
            title: const Text('Эквалайзер', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          ),
          body: SafeArea(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Эквалайзер включён', style: TextStyle(color: Colors.white)),
                  value: eq.enabled,
                  onChanged: eq.setEnabled,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Wrap(
                    spacing: 8,
                    children: EqualizerService.presetNames.map((name) {
                      return ChoiceChip(
                        label: Text(name),
                        selected: false,
                        onSelected: (_) => eq.applyPreset(name),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 24),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: List.generate(EqualizerService.frequencies.length, (i) {
                      return _Band(
                        frequency: EqualizerService.frequencies[i],
                        gain: eq.gains[i],
                        enabled: eq.enabled,
                        onChanged: (v) => eq.setGain(i, v),
                      );
                    }),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: FilledButton(
                    onPressed: eq.reset,
                    child: const Text('Сбросить'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Band extends StatelessWidget {
  final int frequency;
  final double gain;
  final bool enabled;
  final ValueChanged<double> onChanged;

  const _Band({
    required this.frequency,
    required this.gain,
    required this.enabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text('${gain.toStringAsFixed(1)} dB', style: const TextStyle(color: Colors.white54, fontSize: 11)),
        const SizedBox(height: 8),
        SizedBox(
          height: 200,
          child: RotatedBox(
            quarterTurns: -1,
            child: Slider(
              value: gain,
              min: -12,
              max: 12,
              divisions: 24,
              onChanged: enabled ? onChanged : null,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text('${frequency >= 1000 ? '${(frequency / 1000).toStringAsFixed(0)}k' : frequency} Hz',
            style: const TextStyle(color: Colors.white70, fontSize: 11)),
      ],
    );
  }
}