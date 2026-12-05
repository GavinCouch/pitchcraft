import 'package:flutter/material.dart';

import 'screen_layout.dart';

class TunerScreen extends StatefulWidget {
  const TunerScreen({super.key});

  @override
  State<TunerScreen> createState() => _TunerScreenState();
}

class _TunerScreenState extends State<TunerScreen> {
  static const _strings = ['E2', 'A2', 'D3', 'G3', 'B3', 'E4'];
  String _selectedString = _strings.first;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ScreenLayout(
      children: [
        const ScreenIntro(
          title: 'Guitar tuner',
          description: 'Pick a string in standard tuning.',
        ),
        const SizedBox(height: 24),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Text('Sample reading'),
                const SizedBox(height: 10),
                Text(_selectedString, style: theme.textTheme.displayLarge),
                const SizedBox(height: 12),
                const _PitchMeter(cents: -12),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Semantics(
          header: true,
          child: Text('Guitar strings', style: theme.textTheme.titleMedium),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final note in _strings)
              ChoiceChip(
                label: Text(note),
                selected: note == _selectedString,
                onSelected: (_) => setState(() => _selectedString = note),
              ),
          ],
        ),
        const SizedBox(height: 12),
        const Text(
          'This preview uses an example pitch. Your microphone is off.',
        ),
      ],
    );
  }
}

class _PitchMeter extends StatelessWidget {
  const _PitchMeter({required this.cents});

  final int cents;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final position = (cents / 50).clamp(-1.0, 1.0);
    final reading = switch (cents) {
      < 0 => '${cents.abs()} cents flat',
      > 0 => '$cents cents sharp',
      _ => 'In tune',
    };

    return Column(
      children: [
        Text(reading, style: theme.textTheme.titleMedium),
        const SizedBox(height: 12),
        ExcludeSemantics(
          child: Column(
            children: [
              SizedBox(
                height: 24,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      height: 6,
                      decoration: BoxDecoration(
                        color: colors.outlineVariant,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    Container(width: 2, height: 20, color: colors.outline),
                    Align(
                      alignment: Alignment(position, 0),
                      child: Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          color: colors.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 4,
                  children: [Text('Flat'), Text('In tune'), Text('Sharp')],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
