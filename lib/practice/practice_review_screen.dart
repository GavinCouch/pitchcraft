import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../audio/audio_engine_interface.dart';
import '../exercises/exercise_models.dart';
import '../screen_layout.dart';
import 'metronome_controller.dart';
import 'practice_evaluator.dart';
import 'practice_progress_store.dart';

/// Displays note-by-note feedback from [PracticeEvaluator], lets the player mark
/// a difficult passage, and launches a slowed-down passage retry.
class PracticeReviewScreen extends StatefulWidget {
  const PracticeReviewScreen({
    super.key,
    required this.review,
    required this.evaluator,
    required this.progressStore,
    this.isSamplePreview = true,
    this.onProgressRecorded,
  });

  final PracticeReview review;
  final PracticeEvaluator evaluator;
  final PracticeProgressStore progressStore;
  final bool isSamplePreview;
  final VoidCallback? onProgressRecorded;

  @override
  State<PracticeReviewScreen> createState() => _PracticeReviewScreenState();
}

class _PracticeReviewScreenState extends State<PracticeReviewScreen> {
  late int _passageStart;
  late int _passageEnd;
  late int _retryBpm;

  @override
  void initState() {
    super.initState();
    final noteCount = widget.review.noteFeedback.length;
    final recommended = widget.review.recommendedRetryRange;
    if (recommended case (final start, final end)) {
      _passageStart = start;
      _passageEnd = end;
    } else {
      _passageStart = 0;
      _passageEnd = math.max(0, math.min(2, noteCount - 1));
    }
    _retryBpm = widget.review.recommendedRetryBpm;
  }

  void _toggleNoteInPassage(int index) {
    setState(() {
      if (index < _passageStart) {
        _passageStart = index;
      } else if (index > _passageEnd) {
        _passageEnd = index;
      } else if (_passageStart == _passageEnd) {
        // Keep at least one note marked.
        _passageStart = index;
        _passageEnd = index;
      } else if (index == _passageStart) {
        _passageStart = index + 1;
      } else if (index == _passageEnd) {
        _passageEnd = index - 1;
      } else {
        // Narrow to start..index for quick passage marking.
        _passageEnd = index;
      }
    });
  }

  List<int> _retryTempoOptions() {
    final base = widget.review.recommendedRetryBpm;
    final maxBpm = math.max(base, widget.review.tempoBpm);
    final options = <int>{
      math.max(50, base - 20),
      math.max(50, base - 10),
      base,
      math.min(maxBpm, base + 10),
    };
    final sorted = options.toList()..sort();
    return sorted;
  }

  void _openPassageRetry() {
    final sliced = widget.review.exercise.slicePassage(
      _passageStart,
      _passageEnd,
      retryBpm: _retryBpm,
    );
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => PassageRetryScreen(
          passage: sliced,
          tempoBpm: _retryBpm,
          evaluator: widget.evaluator,
          progressStore: widget.progressStore,
          onProgressRecorded: widget.onProgressRecorded,
        ),
      ),
    );
  }

  IconData _iconForOutcome(NoteOutcome outcome) {
    return switch (outcome) {
      NoteOutcome.onTarget => Icons.check_circle_outline,
      NoteOutcome.timingDrift => Icons.schedule,
      NoteOutcome.pitchDrift => Icons.graphic_eq,
      NoteOutcome.pitchAndTimingDrift => Icons.tune,
      NoteOutcome.wrongNote => Icons.error_outline,
      NoteOutcome.missed => Icons.remove_circle_outline,
      NoteOutcome.unclearAudio => Icons.hearing_disabled,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final review = widget.review;
    final scoreLabel = review.gradedCount == 0
        ? 'No notes graded (audio unclear)'
        : '${review.onTargetCount} of ${review.gradedCount} graded notes on target';

    return Scaffold(
      appBar: AppBar(title: const Text('Review')),
      body: SafeArea(
        top: false,
        child: ScreenLayout(
          children: [
            ScreenIntro(
              title: widget.isSamplePreview
                  ? 'Sample feedback'
                  : 'Practice review',
              description:
                  '${review.exercise.title} at ${review.tempoBpm} BPM. Tap any note to adjust your retry passage.',
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(scoreLabel, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (review.averageAbsTimingMs case final avgMs?)
                          Chip(label: Text('Avg timing: ±$avgMs ms')),
                        if (review.averageAbsCents case final avgCents?)
                          Chip(label: Text('Avg pitch: ±$avgCents cents')),
                        if (review.unclearCount > 0)
                          Chip(
                            label: Text(
                              '${review.unclearCount} unclear (not graded)',
                            ),
                          ),
                        if (review.extraNotes.isNotEmpty)
                          Chip(
                            label: Text(
                              '${review.extraNotes.length} stray pluck${review.extraNotes.length == 1 ? '' : 's'}',
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Card(
              child: Column(
                children: [
                  for (var i = 0; i < review.noteFeedback.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    _NoteFeedbackTile(
                      feedback: review.noteFeedback[i],
                      icon: _iconForOutcome(review.noteFeedback[i].outcome),
                      markedForRetry: i >= _passageStart && i <= _passageEnd,
                      onTap: () => _toggleNoteInPassage(i),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),
            ScreenIntro(
              title: 'What to try next',
              description: review.nextStepAdvice,
            ),
            if (review.noteFeedback.isNotEmpty) ...[
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Marked passage: notes ${_passageStart + 1}–${_passageEnd + 1}',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Slow down the marked passage and practice the transition cleanly.',
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final bpm in _retryTempoOptions())
                            ChoiceChip(
                              label: Text('$bpm BPM'),
                              selected: _retryBpm == bpm,
                              onSelected: (_) =>
                                  setState(() => _retryBpm = bpm),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      FilledButton.tonal(
                        onPressed: _openPassageRetry,
                        child: Text('Retry passage at $_retryBpm BPM'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NoteFeedbackTile extends StatelessWidget {
  const _NoteFeedbackTile({
    required this.feedback,
    required this.icon,
    required this.markedForRetry,
    required this.onTap,
  });

  final NoteFeedback feedback;
  final IconData icon;
  final bool markedForRetry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ref = feedback.reference;
    return ListTile(
      selected: markedForRetry,
      leading: Icon(icon),
      title: Text('Note ${ref.index + 1}: ${ref.note} (${ref.compactTab})'),
      subtitle: Text(feedback.summary),
      trailing: markedForRetry
          ? Icon(
              Icons.bookmark,
              color: theme.colorScheme.primary,
              semanticLabel: 'Marked for retry',
            )
          : const Icon(
              Icons.bookmark_border,
              semanticLabel: 'Tap to mark for retry',
            ),
      onTap: onTap,
    );
  }
}

/// Focused retry screen for a marked passage slowed down to a comfortable tempo.
class PassageRetryScreen extends StatefulWidget {
  const PassageRetryScreen({
    super.key,
    required this.passage,
    required this.tempoBpm,
    required this.evaluator,
    required this.progressStore,
    this.onProgressRecorded,
  });

  final Exercise passage;
  final int tempoBpm;
  final PracticeEvaluator evaluator;
  final PracticeProgressStore progressStore;
  final VoidCallback? onProgressRecorded;

  @override
  State<PassageRetryScreen> createState() => _PassageRetryScreenState();
}

class _PassageRetryScreenState extends State<PassageRetryScreen> {
  late final MetronomeController _metronome;
  PracticeReview? _latestReview;

  @override
  void initState() {
    super.initState();
    _metronome = MetronomeController(
      exercise: widget.passage,
      tempoBpm: widget.tempoBpm,
    );
  }

  @override
  void dispose() {
    _metronome.dispose();
    super.dispose();
  }

  Future<void> _runSimulatedRetry(SimulatedTakeScenario scenario) async {
    _metronome.stop();
    final events = SimulatedAudioTakes.generate(
      exercise: widget.passage,
      tempoBpm: widget.tempoBpm,
      scenario: scenario,
    );
    final review = widget.evaluator.evaluate(
      exercise: widget.passage,
      tempoBpm: widget.tempoBpm,
      detectedEvents: events,
    );

    try {
      await widget.progressStore.recordAttempt(
        PracticeAttemptRecord(
          exerciseId: widget.passage.id,
          exerciseTitle: widget.passage.title,
          mode: PracticeMode.passageRetry,
          tempoBpm: widget.tempoBpm,
          onTargetCount: review.onTargetCount,
          gradedCount: review.gradedCount,
          completedAtMs: DateTime.now().millisecondsSinceEpoch,
        ),
      );
      widget.onProgressRecorded?.call();
    } catch (_) {
      // Never block showing the retry review if local storage fails.
    }

    if (!mounted) return;
    setState(() => _latestReview = review);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final passage = widget.passage;

    return Scaffold(
      appBar: AppBar(title: const Text('Passage retry')),
      body: SafeArea(
        top: false,
        child: ScreenLayout(
          children: [
            ScreenIntro(
              title: passage.title,
              description:
                  'Play these ${passage.notes.length} notes at ${widget.tempoBpm} BPM with a ${passage.countInBeats}-beat count-in.',
            ),
            const SizedBox(height: 20),
            AnimatedBuilder(
              animation: _metronome,
              builder: (context, _) {
                final status = switch (_metronome.phase) {
                  MetronomePhase.idle => 'Ready for count-in',
                  MetronomePhase.countingIn =>
                    'Count-in: ${_metronome.countInBeat} / ${passage.countInBeats}',
                  MetronomePhase.playing =>
                    'Beat ${_metronome.beatInBar} (${passage.timeSignature.label})',
                  MetronomePhase.finished => 'Passage finished — review below',
                };

                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(status, style: theme.textTheme.titleMedium),
                        const SizedBox(height: 12),
                        LinearProgressIndicator(value: _metronome.progress),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (var i = 0; i < passage.notes.length; i++)
                              Chip(
                                backgroundColor: _metronome.activeNoteIndex == i
                                    ? theme.colorScheme.primaryContainer
                                    : null,
                                label: Text(
                                  '${passage.notes[i].note} (${passage.notes[i].compactTab})',
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilledButton(
                              onPressed: _metronome.isRunning
                                  ? _metronome.stop
                                  : _metronome.start,
                              child: Text(
                                _metronome.isRunning
                                    ? 'Stop count-in'
                                    : 'Start count-in',
                              ),
                            ),
                            FilledButton.tonal(
                              onPressed: () =>
                                  _runSimulatedRetry(SimulatedTakeScenario.clean),
                              child: const Text('Check clean retry'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            if (_latestReview case final review?) ...[
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Retry result', style: theme.textTheme.titleLarge),
                      const SizedBox(height: 8),
                      Text(
                        '${review.onTargetCount}/${review.gradedCount} notes on target at ${review.tempoBpm} BPM.',
                      ),
                      const SizedBox(height: 8),
                      Text(review.nextStepAdvice),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
