import 'package:flutter/material.dart';

import '../audio/audio_engine_interface.dart';
import '../exercises/exercise_models.dart';
import '../practice/practice_progress_store.dart';
import '../screen_layout.dart';
import 'musical_detective_controller.dart';

/// Ear-training screen: listen to a short phrase and find its notes by ear,
/// with replay, slow-down, and note reveal support.
class MusicalDetectiveScreen extends StatefulWidget {
  const MusicalDetectiveScreen({
    super.key,
    required this.exercises,
    required this.initialExercise,
    required this.startingTempoBpm,
    required this.progressStore,
    this.onProgressRecorded,
  });

  final List<Exercise> exercises;
  final Exercise initialExercise;
  final int startingTempoBpm;
  final PracticeProgressStore progressStore;
  final VoidCallback? onProgressRecorded;

  @override
  State<MusicalDetectiveScreen> createState() => _MusicalDetectiveScreenState();
}

class _MusicalDetectiveScreenState extends State<MusicalDetectiveScreen> {
  late Exercise _selectedExercise;
  late MusicalDetectiveController _controller;
  bool _recordedCompletion = false;

  @override
  void initState() {
    super.initState();
    _selectedExercise = widget.initialExercise;
    _controller = _createController(_selectedExercise);
  }

  MusicalDetectiveController _createController(Exercise exercise) {
    return MusicalDetectiveController(
      sourceExercise: exercise,
      baseTempoBpm: widget.startingTempoBpm,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _selectExercise(Exercise exercise) {
    if (exercise.id == _selectedExercise.id) return;
    _controller.dispose();
    setState(() {
      _selectedExercise = exercise;
      _recordedCompletion = false;
      _controller = _createController(exercise);
    });
  }

  Future<void> _maybeSaveCompletion() async {
    if (!_controller.isComplete || _recordedCompletion) return;
    _recordedCompletion = true;
    try {
      await widget.progressStore.recordAttempt(
        PracticeAttemptRecord(
          exerciseId: _controller.phrase.id,
          exerciseTitle: _controller.phrase.title,
          mode: PracticeMode.musicalDetective,
          tempoBpm: _controller.activeTempoBpm,
          onTargetCount: _controller.solvedByEarCount,
          gradedCount: _controller.phrase.notes.length,
          completedAtMs: DateTime.now().millisecondsSinceEpoch,
        ),
      );
      widget.onProgressRecorded?.call();
    } catch (_) {
      // Keep UI responsive even if local progress storage fails.
    }
  }

  void _guessNote(int midi) {
    _controller.submitSingleNote(midi: midi);
    _maybeSaveCompletion();
  }

  void _revealNext() {
    _controller.revealNextNote();
    _maybeSaveCompletion();
  }

  void _simulateGuitarAttempt() {
    final simulatedEvents = SimulatedAudioTakes.generate(
      exercise: _controller.phrase,
      tempoBpm: _controller.activeTempoBpm,
      scenario: SimulatedTakeScenario.clean,
    );
    _controller.submitPlayedTake(simulatedEvents);
    _maybeSaveCompletion();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Musical Detective')),
      body: SafeArea(
        top: false,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final phrase = _controller.phrase;
            final activeSlot = _controller.activeSlotIndex;

            return ScreenLayout(
              children: [
                const ScreenIntro(
                  title: 'Musical Detective',
                  description:
                      'Listen to a short phrase and figure out its notes by ear. Replay it, slow it down, or reveal a note when stuck.',
                ),
                const SizedBox(height: 16),
                Semantics(
                  header: true,
                  child: Text(
                    'Choose a mystery phrase',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final exercise in widget.exercises)
                      ChoiceChip(
                        label: Text(exercise.title),
                        selected: exercise.id == _selectedExercise.id,
                        onSelected: (_) => _selectExercise(exercise),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Mystery phrase (${_controller.activeTempoBpm} BPM)',
                          style: theme.textTheme.titleLarge,
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (var i = 0; i < phrase.notes.length; i++)
                              _MysteryNoteSlot(
                                index: i,
                                reference: phrase.notes[i],
                                solved: _controller.solvedIndices.contains(i),
                                revealed: _controller.revealedIndices.contains(i),
                                isActive: activeSlot == i,
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Semantics(
                          liveRegion: true,
                          child: Text(_controller.statusMessage),
                        ),
                        if (_controller.activeHint case final hint?) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Hint: $hint',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilledButton.tonal(
                              onPressed: _controller.replayPhrase,
                              child: Text(
                                _controller.replayCount == 0
                                    ? 'Replay phrase'
                                    : 'Replay (${_controller.replayCount})',
                              ),
                            ),
                            OutlinedButton(
                              onPressed: _controller.toggleSlowDown,
                              child: Text(
                                _controller.slowedDown
                                    ? 'Normal speed'
                                    : 'Slow down',
                              ),
                            ),
                            OutlinedButton(
                              onPressed: _controller.isComplete
                                  ? null
                                  : _revealNext,
                              child: const Text('Reveal note'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _controller.isComplete
                              ? 'Phrase complete'
                              : 'Guess note ${(activeSlot ?? 0) + 1}',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Tap a note to check by ear, or simulate a guitar take while live mic audio is offline.',
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final midi in _controller.candidateMidis)
                              ActionChip(
                                label: Text(MusicTheory.midiToNoteName(midi)),
                                onPressed: _controller.isComplete
                                    ? null
                                    : () => _guessNote(midi),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilledButton(
                              onPressed: _controller.isComplete
                                  ? null
                                  : _simulateGuitarAttempt,
                              child: const Text('Simulate guitar answer'),
                            ),
                            TextButton(
                              onPressed: () {
                                _recordedCompletion = false;
                                _controller.reset();
                              },
                              child: const Text('Reset puzzle'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MysteryNoteSlot extends StatelessWidget {
  const _MysteryNoteSlot({
    required this.index,
    required this.reference,
    required this.solved,
    required this.revealed,
    required this.isActive,
  });

  final int index;
  final ReferenceNote reference;
  final bool solved;
  final bool revealed;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final known = solved || revealed;
    final label = known
        ? '${reference.note} (${reference.compactTab})'
        : 'Note ${index + 1}: ?';

    final color = solved
        ? theme.colorScheme.primaryContainer
        : revealed
        ? theme.colorScheme.secondaryContainer
        : isActive
        ? theme.colorScheme.surfaceContainerHighest
        : null;

    return Chip(
      backgroundColor: color,
      avatar: Icon(
        solved
            ? Icons.check
            : revealed
            ? Icons.visibility_outlined
            : Icons.help_outline,
        size: 18,
      ),
      label: Text(label),
    );
  }
}
