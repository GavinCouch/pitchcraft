import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'exercises/exercise_repository.dart';
import 'practice/practice_progress_store.dart';
import 'practice_screen.dart';
import 'settings_screen.dart';
import 'tempo_preferences.dart';
import 'tuner_screen.dart';

class PitchcraftApp extends StatelessWidget {
  const PitchcraftApp({
    super.key,
    required this.preferences,
    this.exerciseRepository,
    this.progressStore,
  });

  final TempoPreferences preferences;
  final ExerciseRepository? exerciseRepository;
  final PracticeProgressStore? progressStore;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pitchcraft',
      debugShowCheckedModeBanner: false,
      theme: pitchcraftTheme(Brightness.light),
      darkTheme: pitchcraftTheme(Brightness.dark),
      home: _AppShell(
        preferences: preferences,
        exerciseRepository: exerciseRepository,
        progressStore: progressStore,
      ),
    );
  }
}

class _AppShell extends StatefulWidget {
  const _AppShell({
    required this.preferences,
    this.exerciseRepository,
    this.progressStore,
  });

  final TempoPreferences preferences;
  final ExerciseRepository? exerciseRepository;
  final PracticeProgressStore? progressStore;

  @override
  State<_AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<_AppShell> {
  late final ExerciseRepository _fallbackExerciseRepository =
      AssetExerciseRepository();
  late final PracticeProgressStore _fallbackProgressStore =
      InMemoryPracticeProgressStore();

  int _destination = 0;
  int _tempo = defaultPracticeTempo;
  bool _loadingTempo = true;
  bool _savingTempo = false;
  bool _loadFailed = false;
  bool _saveFailed = false;

  ExerciseRepository get _exerciseRepository =>
      widget.exerciseRepository ?? _fallbackExerciseRepository;

  PracticeProgressStore get _progressStore =>
      widget.progressStore ?? _fallbackProgressStore;

  @override
  void initState() {
    super.initState();
    _loadTempo();
  }

  Future<void> _loadTempo() async {
    try {
      final tempo = await widget.preferences.load();
      if (!mounted) return;
      setState(() {
        _tempo = tempo;
        _loadingTempo = false;
        _loadFailed = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingTempo = false;
        _loadFailed = true;
      });
    }
  }

  Future<void> _saveTempo(int tempo) async {
    if (tempo == _tempo || _loadingTempo || _savingTempo || _loadFailed) return;
    setState(() {
      _savingTempo = true;
      _saveFailed = false;
    });

    try {
      await widget.preferences.save(tempo);
      if (!mounted) return;
      setState(() {
        _tempo = tempo;
        _savingTempo = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _savingTempo = false;
        _saveFailed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            PitchcraftMark(),
            SizedBox(width: 12),
            Flexible(
              child: Text(
                'Pitchcraft',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: IndexedStack(
          index: _destination,
          children: [
            const TunerScreen(),
            PracticeScreen(
              tempo: _tempo,
              exerciseRepository: _exerciseRepository,
              progressStore: _progressStore,
              isActive: _destination == 1,
            ),
            SettingsScreen(
              tempo: _tempo,
              busy: _loadingTempo || _savingTempo,
              error: _loadFailed
                  ? 'Your saved tempo could not be loaded.'
                  : _saveFailed
                  ? 'Your tempo could not be saved. Try again.'
                  : null,
              onSelect: _loadFailed ? null : _saveTempo,
              onRetry: _loadFailed
                  ? () {
                      setState(() => _loadingTempo = true);
                      _loadTempo();
                    }
                  : null,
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
