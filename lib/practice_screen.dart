import 'package:flutter/material.dart';

import 'audio/audio_engine_interface.dart';
import 'detective/musical_detective_screen.dart';
import 'exercises/exercise_models.dart';
import 'exercises/exercise_repository.dart';
import 'practice/metronome_controller.dart';
import 'practice/practice_evaluator.dart';
import 'practice/practice_progress_store.dart';
import 'practice/practice_review_screen.dart';
import 'screen_layout.dart';

class PracticeScreen extends StatefulWidget {
  const PracticeScreen({
    super.key,
    required this.tempo,
    required this.exerciseRepository,
    required this.progressStore,
    this.evaluator = const PracticeEvaluator(),
    this.isActive = true,
  });

  final int tempo;
  final ExerciseRepository exerciseRepository;
  final PracticeProgressStore progressStore;
  final PracticeEvaluator evaluator;
  final bool isActive;

  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen> {
  List<Exercise> _exercises = const [];
  List<PracticeAttemptRecord> _recentAttempts = const [];
  int _selectedExerciseIndex = 0;
  SimulatedTakeScenario _scenario = SimulatedTakeScenario.realistic;
  bool _loading = true;
  String? _loadError;
  MetronomeController? _metronome;

  Exercise? get _activeExercise =>
      _exercises.isEmpty ? null : _exercises[_selectedExerciseIndex];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void didUpdateWidget(covariant PracticeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tempo != widget.tempo) {
      _metronome?.updateTempo(widget.tempo);
    }
    if (oldWidget.isActive && !widget.isActive) {
      _metronome?.stop();
    }
    if (oldWidget.exerciseRepository != widget.exerciseRepository ||
        oldWidget.progressStore != widget.progressStore) {
      _loadData();
    }
  }

  @override
  void dispose() {
    _metronome?.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final exercises = await widget.exerciseRepository.loadAll();
      final recent = await widget.progressStore.loadRecent(limit: 5);
      if (!mounted) return;
      _metronome?.dispose();
      _metronome = exercises.isEmpty
          ? null
          : MetronomeController(
              exercise: exercises.first,
              tempoBpm: widget.tempo,
            );
      setState(() {
        _exercises = exercises;
        _recentAttempts = recent;
        _selectedExerciseIndex = 0;
        _loading = false;
        _loadError = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = 'Bundled exercises could not be loaded.';
      });
    }
  }

  Future<void> _refreshProgress() async {
    try {
      final recent = await widget.progressStore.loadRecent(limit: 5);
      if (!mounted) return;
      setState(() => _recentAttempts = recent);
    } catch (_) {
      // Keep existing UI state if local progress read fails.
    }
  }

  void _selectExercise(int index) {
    if (index == _selectedExerciseIndex || index < 0 || index >= _exercises.length) {
      return;
    }
    _metronome?.dispose();
    final nextExercise = _exercises[index];
    setState(() {
      _selectedExerciseIndex = index;
      _metronome = MetronomeController(
        exercise: nextExercise,
        tempoBpm: widget.tempo,
      );
    });
  }

  Future<void> _openEvaluatedReview() async {
    final exercise = _activeExercise;
    if (exercise == null) return;
    _metronome?.stop();

    final events = SimulatedAudioTakes.generate(
      exercise: exercise,
      tempoBpm: widget.tempo,
      scenario: _scenario,
    );
    final review = widget.evaluator.evaluate(
      exercise: exercise,
      tempoBpm: widget.tempo,
      detectedEvents: events,
    );

    try {
      await widget.progressStore.recordAttempt(
        PracticeAttemptRecord(
          exerciseId: exercise.id,
          exerciseTitle: exercise.title,
          mode: PracticeMode.melodyPractice,
          tempoBpm: widget.tempo,
          onTargetCount: review.onTargetCount,
          gradedCount: review.gradedCount,
          completedAtMs: DateTime.now().millisecondsSinceEpoch,
        ),
      );
      await _refreshProgress();
    } catch (_) {
      // Never block viewing feedback if local storage fails.
    }

    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => PracticeReviewScreen(
          review: review,
          evaluator: widget.evaluator,
          progressStore: widget.progressStore,
          isSamplePreview: true,
          onProgressRecorded: _refreshProgress,
        ),
      ),
    );
  }

  void _openMusicalDetective() {
    final exercise = _activeExercise;
    if (exercise == null) return;
    _metronome?.stop();
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => MusicalDetectiveScreen(
          exercises: _exercises,
          initialExercise: exercise,
          startingTempoBpm: widget.tempo,
          progressStore: widget.progressStore,
          onProgressRecorded: _refreshProgress,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activeExercise = _activeExercise;

    return ScreenLayout(
      children: [
        const ScreenIntro(
          title: 'Melody practice',
          description:
              'Play a short phrase and find one part to work on again.',
        ),
        const SizedBox(height: 12),
        Text('Your starting tempo is ${widget.tempo} BPM.'),
        const SizedBox(height: 20),
        if (_loading)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('Loading bundled guitar exercises...'),
            ),
          )
        else if (_loadError case final message?)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(message),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () {
                      setState(() => _loading = true);
                      _loadData();
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          )
        else if (activeExercise != null) ...[
          Semantics(
            header: true,
            child: Text('Choose a melody', style: theme.textTheme.titleMedium),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < _exercises.length; i++)
                ChoiceChip(
                  label: Text(_exercises[i].title),
                  selected: i == _selectedExerciseIndex,
                  onSelected: (_) => _selectExercise(i),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.graphic_eq, color: theme.colorScheme.primary),
                  const SizedBox(height: 12),
                  Text(activeExercise.title, style: theme.textTheme.titleLarge),
                  const SizedBox(height: 6),
                  Text(activeExercise.subtitle),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Chip(label: Text(activeExercise.difficulty.label)),
                      Chip(label: Text(activeExercise.timeSignature.label)),
                      Chip(label: Text(activeExercise.keySignature)),
                      Chip(label: Text('${activeExercise.notes.length} notes')),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Source: ${activeExercise.source}',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 16),
                  if (_metronome case final metronome?)
                    AnimatedBuilder(
                      animation: metronome,
                      builder: (context, _) {
                        final phaseLabel = switch (metronome.phase) {
                          MetronomePhase.idle =>
                            '${activeExercise.countInBeats}-beat count-in at ${widget.tempo} BPM',
                          MetronomePhase.countingIn =>
                            'Count-in: ${metronome.countInBeat} / ${activeExercise.countInBeats}',
                          MetronomePhase.playing =>
                            'Playing beat ${metronome.beatInBar} of ${activeExercise.timeSignature.beatsPerBar}',
                          MetronomePhase.finished => 'Count-in take complete',
                        };

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(phaseLabel, style: theme.textTheme.titleSmall),
                            const SizedBox(height: 8),
                            LinearProgressIndicator(value: metronome.progress),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                for (var i = 0; i < activeExercise.notes.length; i++)
                                  Chip(
                                    backgroundColor:
                                        metronome.activeNoteIndex == i
                                            ? theme.colorScheme.primaryContainer
                                            : null,
                                    label: Text(
                                      '${activeExercise.notes[i].note} (${activeExercise.notes[i].compactTab})',
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton(
                              onPressed: metronome.isRunning
                                  ? metronome.stop
                                  : metronome.start,
                              child: Text(
                                metronome.isRunning
                                    ? 'Stop metronome'
                                    : 'Play count-in & metronome',
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  const SizedBox(height: 16),
                  Text(
                    'Preview take scenario',
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final option in SimulatedTakeScenario.values)
                        ChoiceChip(
                          label: Text(option.label),
                          selected: _scenario == option,
                          onSelected: (_) => setState(() => _scenario = option),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(_scenario.description, style: theme.textTheme.bodySmall),
                  const SizedBox(height: 16),
                  FilledButton.tonal(
                    onPressed: _openEvaluatedReview,
                    child: const Text('View sample feedback'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.hearing, color: theme.colorScheme.primary),
                  const SizedBox(height: 12),
                  Text('Musical Detective', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 8),
                  const Text(
                    'Listen to a short phrase and figure out its notes by ear. Replay, slow down, or reveal a note when stuck.',
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _openMusicalDetective,
                    child: const Text('Open Musical Detective'),
                  ),
                ],
              ),
            ),
          ),
          if (_recentAttempts.isNotEmpty) ...[
            const SizedBox(height: 20),
            Semantics(
              header: true,
              child: Text(
                'Recent local progress',
                style: theme.textTheme.titleMedium,
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  for (var i = 0; i < _recentAttempts.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    ListTile(
                      title: Text(_recentAttempts[i].exerciseTitle),
                      subtitle: Text(
                        '${_recentAttempts[i].mode.label} • ${_recentAttempts[i].tempoBpm} BPM • ${_recentAttempts[i].scoreSummary}',
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ],
    );
  }
}
