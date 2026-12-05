import 'package:flutter/material.dart';

import 'screen_layout.dart';
import 'tempo_preferences.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.tempo,
    required this.busy,
    required this.error,
    required this.onSelect,
    required this.onRetry,
  });

  final int tempo;
  final bool busy;
  final String? error;
  final ValueChanged<int>? onSelect;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ScreenLayout(
      children: [
        const ScreenIntro(
          title: 'Settings',
          description: 'Your preferences are saved on this device.',
        ),
        const SizedBox(height: 24),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Starting tempo', style: theme.textTheme.titleLarge),
                const SizedBox(height: 8),
                const Text('Choose a default tempo for melody practice.'),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final option in practiceTempos)
                      ChoiceChip(
                        label: Text('$option BPM'),
                        selected: tempo == option,
                        onSelected: busy || onSelect == null
                            ? null
                            : (selected) {
                                if (selected) onSelect!(option);
                              },
                      ),
                  ],
                ),
                if (busy) ...[
                  const SizedBox(height: 12),
                  const LinearProgressIndicator(
                    semanticsLabel: 'Updating tempo',
                  ),
                ],
                if (error case final message?) ...[
                  const SizedBox(height: 12),
                  Semantics(liveRegion: true, child: Text(message)),
                ],
                if (onRetry != null)
                  TextButton(
                    onPressed: busy ? null : onRetry,
                    child: const Text('Retry loading'),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
