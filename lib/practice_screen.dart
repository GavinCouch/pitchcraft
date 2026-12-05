import 'package:flutter/material.dart';

import 'screen_layout.dart';

class PracticeScreen extends StatelessWidget {
  const PracticeScreen({super.key, required this.tempo});

  final int tempo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ScreenLayout(
      children: [
        const ScreenIntro(
          title: 'Melody practice',
          description:
              'Play a short phrase and find one part to work on again.',
        ),
        const SizedBox(height: 24),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.graphic_eq, color: theme.colorScheme.primary),
                const SizedBox(height: 16),
                Text('Practice preview', style: theme.textTheme.titleLarge),
                const SizedBox(height: 8),
                const Text('See how a take can be reviewed note by note.'),
                const SizedBox(height: 12),
                Text('Your starting tempo is $tempo BPM.'),
                const SizedBox(height: 20),
                FilledButton.tonal(
                  onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(builder: (_) => const _SampleReview()),
                  ),
                  child: const Text('View sample feedback'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SampleReview extends StatelessWidget {
  const _SampleReview();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Practice')),
      body: const SafeArea(
        top: false,
        child: ScreenLayout(
          children: [
            ScreenIntro(
              title: 'Sample feedback',
              description: 'An example review of a short guitar phrase.',
            ),
            SizedBox(height: 24),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(Icons.check_circle_outline),
                    title: Text('First note'),
                    subtitle: Text('On time and in tune'),
                  ),
                  Divider(height: 1),
                  ListTile(
                    leading: Icon(Icons.schedule),
                    title: Text('Second note'),
                    subtitle: Text('Started late'),
                  ),
                  Divider(height: 1),
                  ListTile(
                    leading: Icon(Icons.graphic_eq),
                    title: Text('Third note'),
                    subtitle: Text('Played 12 cents sharp'),
                  ),
                ],
              ),
            ),
            SizedBox(height: 24),
            _RetrySuggestion(),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: Center(
          heightFactor: 1,
          child: TextButton(
            style: TextButton.styleFrom(
              foregroundColor: theme.colorScheme.primary,
            ),
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Back to practice'),
          ),
        ),
      ),
    );
  }
}

class _RetrySuggestion extends StatelessWidget {
  const _RetrySuggestion();

  @override
  Widget build(BuildContext context) {
    return const ScreenIntro(
      title: 'What to try next',
      description: 'Slow down and play the first two notes again. Keep the gap between them even.',
    );
  }
}
