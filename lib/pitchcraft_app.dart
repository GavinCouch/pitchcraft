import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'screen_layout.dart';

class PitchcraftApp extends StatelessWidget {
  const PitchcraftApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pitchcraft',
      debugShowCheckedModeBanner: false,
      theme: pitchcraftTheme(Brightness.light),
      darkTheme: pitchcraftTheme(Brightness.dark),
      home: const _AppShell(),
    );
  }
}

class _AppShell extends StatefulWidget {
  const _AppShell();

  @override
  State<_AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<_AppShell> {
  int _destination = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [PitchcraftMark(), SizedBox(width: 12), Text('Pitchcraft')],
        ),
      ),
      body: SafeArea(
        top: false,
        child: IndexedStack(
          index: _destination,
          children: const [
            ScreenLayout(
              children: [
                ScreenIntro(
                  title: 'Guitar tuner',
                  description: 'Tune one string at a time.',
                ),
              ],
            ),
            ScreenLayout(
              children: [
                ScreenIntro(
                  title: 'Practice',
                  description: 'Work through a short melody.',
                ),
              ],
            ),
            ScreenLayout(
              children: [
                ScreenIntro(
                  title: 'Settings',
                  description: 'Set your practice preferences.',
                ),
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _destination,
        onDestinationSelected: (index) => setState(() => _destination = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.tune), label: 'Tune'),
          NavigationDestination(
            icon: Icon(Icons.music_note),
            label: 'Practice',
          ),
          NavigationDestination(icon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
  }
}
