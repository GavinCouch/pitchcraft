import 'dart:math' as math;

import '../audio/audio_engine_interface.dart';
import '../exercises/exercise_models.dart';

/// Tunable grading thresholds calibrated during musician testing.
class EvaluationConfig {
  const EvaluationConfig({
    this.minConfidence = 0.65,
    this.maxMatchWindowMs = 260,
    this.timingToleranceMs = 65,
    this.tuningToleranceCents = 15,
    this.minRetryBpm = 60,
    this.retryStepDownBpm = 20,
  });

  /// Minimum pitch/onset detector confidence required to grade a note.
  final double minConfidence;

  /// Maximum absolute onset distance (ms) to associate a detected note with an expected beat.
  final int maxMatchWindowMs;

  /// Allowed early/late window (ms) still considered "on time".
  final int timingToleranceMs;

  /// Allowed sharp/flat deviation (cents) still considered "in tune".
  final int tuningToleranceCents;

  /// Floor tempo when recommending a slowed-down passage retry.
  final int minRetryBpm;

  /// Default BPM reduction when retrying a difficult passage.
  final int retryStepDownBpm;
}

enum NoteOutcome {
  onTarget,
  timingDrift,
  pitchDrift,
  pitchAndTimingDrift,
  wrongNote,
  missed,
  unclearAudio,
}

class NoteFeedback {
  const NoteFeedback({
    required this.reference,
    required this.outcome,
    required this.summary,
    this.timingErrorMs,
    this.centsOffset,
    this.playedNote,
    this.playedMidi,
    this.confidence,
  });

  final ReferenceNote reference;
  final NoteOutcome outcome;
  final String summary;
  final int? timingErrorMs;
  final int? centsOffset;
  final String? playedNote;
  final int? playedMidi;
  final double? confidence;

  /// Unclear audio is intentionally excluded from grading so noisy environments
  /// never produce unfair error reports.
  bool get isGraded => outcome != NoteOutcome.unclearAudio;

  bool get needsWork =>
      outcome != NoteOutcome.onTarget && outcome != NoteOutcome.unclearAudio;
}

class PracticeReview {
  const PracticeReview({
    required this.exercise,
    required this.tempoBpm,
    required this.noteFeedback,
    required this.extraNotes,
    required this.nextStepAdvice,
    required this.recommendedRetryBpm,
    this.recommendedRetryRange,
  });

  final Exercise exercise;
  final int tempoBpm;
  final List<NoteFeedback> noteFeedback;
  final List<DetectedNoteEvent> extraNotes;
  final String nextStepAdvice;
  final int recommendedRetryBpm;
  final (int start, int end)? recommendedRetryRange;

  int get totalNotes => noteFeedback.length;

  int get unclearCount =>
      noteFeedback.where((n) => n.outcome == NoteOutcome.unclearAudio).length;

  int get gradedCount => noteFeedback.where((n) => n.isGraded).length;

  int get onTargetCount =>
      noteFeedback.where((n) => n.outcome == NoteOutcome.onTarget).length;

  int get issueCount => noteFeedback.where((n) => n.needsWork).length;

  double? get accuracyFraction =>
      gradedCount == 0 ? null : onTargetCount / gradedCount;

  int? get averageAbsTimingMs {
    final values = [
      for (final item in noteFeedback)
        if (item.timingErrorMs case final err?) err.abs(),
    ];
    if (values.isEmpty) return null;
    return (values.reduce((a, b) => a + b) / values.length).round();
  }

  int? get averageAbsCents {
    final values = [
      for (final item in noteFeedback)
        if (item.centsOffset case final cents?) cents.abs(),
    ];
    if (values.isEmpty) return null;
    return (values.reduce((a, b) => a + b) / values.length).round();
  }
}

/// Compares a musician's detected notes against a reference [Exercise] at [tempoBpm].
class PracticeEvaluator {
  const PracticeEvaluator({this.config = const EvaluationConfig()});

  final EvaluationConfig config;

  PracticeReview evaluate({
    required Exercise exercise,
    required int tempoBpm,
    required List<DetectedNoteEvent> detectedEvents,
  }) {
    if (tempoBpm <= 0) {
      throw ArgumentError.value(tempoBpm, 'tempoBpm', 'must be positive');
    }
    final expected = exercise.notes;
    if (expected.isEmpty) {
      return PracticeReview(
        exercise: exercise,
        tempoBpm: tempoBpm,
        noteFeedback: const [],
        extraNotes: const [],
        nextStepAdvice: 'This exercise has no reference notes to grade.',
        recommendedRetryBpm: math.max(
          config.minRetryBpm,
          tempoBpm - config.retryStepDownBpm,
        ),
      );
    }
    final events = List<DetectedNoteEvent>.of(detectedEvents)
      ..sort((a, b) => a.onsetMs.compareTo(b.onsetMs));

    final alignment = _alignMonotonic(expected, events, tempoBpm);
    final usedEventIndices = <int>{};
    final feedback = <NoteFeedback>[];

    for (var i = 0; i < expected.length; i++) {
      final ref = expected[i];
      final targetMs = ref.expectedStartMs(tempoBpm);
      final eventIdx = alignment[i];

      if (eventIdx == null) {
        feedback.add(
          NoteFeedback(
            reference: ref,
            outcome: NoteOutcome.missed,
            summary: 'Missed ${ref.note} (${ref.compactTab})',
          ),
        );
        continue;
      }

      usedEventIndices.add(eventIdx);
      final actual = events[eventIdx];
      feedback.add(_gradeMatchedNote(ref, targetMs, actual));
    }

    final extraNotes = [
      for (var j = 0; j < events.length; j++)
        if (!usedEventIndices.contains(j) &&
            events[j].confidence >= config.minConfidence)
          events[j],
    ];

    final retryRange = _recommendPassageRange(feedback);
    final retryBpm = math.max(
      config.minRetryBpm,
      tempoBpm - config.retryStepDownBpm,
    );
    final advice = _buildNextStepAdvice(
      feedback: feedback,
      tempoBpm: tempoBpm,
      retryBpm: retryBpm,
      retryRange: retryRange,
      extraCount: extraNotes.length,
    );

    return PracticeReview(
      exercise: exercise,
      tempoBpm: tempoBpm,
      noteFeedback: List<NoteFeedback>.unmodifiable(feedback),
      extraNotes: List<DetectedNoteEvent>.unmodifiable(extraNotes),
      nextStepAdvice: advice,
      recommendedRetryBpm: retryBpm,
      recommendedRetryRange: retryRange,
    );
  }

  /// Monotonic dynamic-programming alignment so skipping one note or hitting an extra
  /// ghost pluck never shifts the remaining melody out of sync.
  List<int?> _alignMonotonic(
    List<ReferenceNote> expected,
    List<DetectedNoteEvent> events,
    int tempoBpm,
  ) {
    final n = expected.length;
    final m = events.length;
    final skipExpectedCost = config.maxMatchWindowMs + 100.0;
    const skipEventCost = 120.0;

    final dp = List.generate(
      n + 1,
      (_) => List<double>.filled(m + 1, double.infinity),
    );
    // 0 = match (i-1, j-1), 1 = skip expected i-1, 2 = skip event j-1
    final parent = List.generate(n + 1, (_) => List<int>.filled(m + 1, -1));

    dp[0][0] = 0;
    for (var i = 1; i <= n; i++) {
      dp[i][0] = dp[i - 1][0] + skipExpectedCost;
      parent[i][0] = 1;
    }
    for (var j = 1; j <= m; j++) {
      dp[0][j] = dp[0][j - 1] + skipEventCost;
      parent[0][j] = 2;
    }

    for (var i = 1; i <= n; i++) {
      final ref = expected[i - 1];
      final targetMs = ref.expectedStartMs(tempoBpm);

      for (var j = 1; j <= m; j++) {
        // Option 1: skip expected note (missed)
        var best = dp[i - 1][j] + skipExpectedCost;
        var move = 1;

        // Option 2: skip detected event (extra/stray pluck)
        final skipEv = dp[i][j - 1] + skipEventCost;
        if (skipEv < best) {
          best = skipEv;
          move = 2;
        }

        // Option 3: match expected[i-1] with events[j-1] if within match window
        final ev = events[j - 1];
        final timeDiff = (ev.onsetMs - targetMs).abs();
        if (timeDiff <= config.maxMatchWindowMs) {
          final pitchPenalty = ev.detectedMidi == ref.midi ? 0.0 : 80.0;
          final confPenalty = ev.confidence < config.minConfidence ? 40.0 : 0.0;
          final matchCost =
              dp[i - 1][j - 1] + timeDiff + pitchPenalty + confPenalty;
          if (matchCost < best) {
            best = matchCost;
            move = 0;
          }
        }

        dp[i][j] = best;
        parent[i][j] = move;
      }
    }

    final result = List<int?>.filled(n, null);
    var i = n;
    var j = m;
    while (i > 0 || j > 0) {
      final move = parent[i][j];
      if (move == 0) {
        result[i - 1] = j - 1;
        i--;
        j--;
      } else if (move == 1) {
        i--;
      } else {
        j--;
      }
    }
    return result;
  }

  NoteFeedback _gradeMatchedNote(
    ReferenceNote ref,
    int targetMs,
    DetectedNoteEvent actual,
  ) {
    // Priority 1: never make confident judgments when audio signal is unclear.
    if (actual.confidence < config.minConfidence) {
      return NoteFeedback(
        reference: ref,
        outcome: NoteOutcome.unclearAudio,
        confidence: actual.confidence,
        summary: 'Signal unclear — not graded (background noise or soft pluck)',
      );
    }

    // Priority 2: distinguish an incorrect note from a note that is slightly sharp/flat.
    if (actual.detectedMidi != ref.midi) {
      final semitoneDiff = actual.detectedMidi - ref.midi;
      final absSemitones = semitoneDiff.abs();
      final direction = semitoneDiff > 0 ? 'high' : 'low';
      final unit = absSemitones == 1 ? 'fret' : 'frets';
      return NoteFeedback(
        reference: ref,
        outcome: NoteOutcome.wrongNote,
        playedNote: actual.detectedNote,
        playedMidi: actual.detectedMidi,
        timingErrorMs: actual.onsetMs - targetMs,
        confidence: actual.confidence,
        summary:
            'Played ${actual.detectedNote} instead of ${ref.note} ($absSemitones $unit $direction)',
      );
    }

    // Priority 3: evaluate onset timing and pitch intonation in cents.
    final timingError = actual.onsetMs - targetMs;
    final cents = actual.centsOffset;
    final offTime = timingError.abs() > config.timingToleranceMs;
    final outOfTune = cents.abs() > config.tuningToleranceCents;

    final timingPhrase = timingError < -config.timingToleranceMs
        ? 'started ${timingError.abs()} ms early'
        : timingError > config.timingToleranceMs
        ? 'started $timingError ms late'
        : 'on time';

    final pitchPhrase = cents > config.tuningToleranceCents
        ? '$cents cents sharp'
        : cents < -config.tuningToleranceCents
        ? '${cents.abs()} cents flat'
        : 'in tune';

    final (outcome, summary) = switch ((offTime, outOfTune)) {
      (false, false) => (NoteOutcome.onTarget, 'On time and in tune'),
      (true, false) => (
        NoteOutcome.timingDrift,
        _capitalize(timingPhrase),
      ),
      (false, true) => (NoteOutcome.pitchDrift, 'Played $pitchPhrase'),
      (true, true) => (
        NoteOutcome.pitchAndTimingDrift,
        '${_capitalize(timingPhrase)} and $pitchPhrase',
      ),
    };

    return NoteFeedback(
      reference: ref,
      outcome: outcome,
      summary: summary,
      timingErrorMs: timingError,
      centsOffset: cents,
      playedNote: actual.detectedNote,
      playedMidi: actual.detectedMidi,
      confidence: actual.confidence,
    );
  }

  (int start, int end)? _recommendPassageRange(List<NoteFeedback> feedback) {
    final issues = [
      for (var i = 0; i < feedback.length; i++)
        if (feedback[i].needsWork) i,
    ];
    if (issues.isEmpty) return null;

    // Pick the densest window of up to 4 notes covering the issues,
    // including one lead-in note before the first trouble note when possible.
    if (issues.last - issues.first <= 3) {
      final start = math.max(0, issues.first - 1);
      final end = math.min(feedback.length - 1, math.max(issues.last, start + 1));
      return (start, end);
    }

    var bestStart = issues.first;
    var bestEnd = math.min(feedback.length - 1, issues.first + 3);
    var bestCount = -1;

    for (var s = 0; s < feedback.length; s++) {
      final e = math.min(feedback.length - 1, s + 3);
      var count = 0;
      for (var k = s; k <= e; k++) {
        if (feedback[k].needsWork) count++;
      }
      if (count > bestCount) {
        bestCount = count;
        bestStart = s;
        bestEnd = e;
      }
    }

    final withLeadIn = math.max(0, bestStart - 1);
    final adjustedEnd = math.min(bestEnd, withLeadIn + 3);
    return (withLeadIn, adjustedEnd);
  }

  String _buildNextStepAdvice({
    required List<NoteFeedback> feedback,
    required int tempoBpm,
    required int retryBpm,
    required (int start, int end)? retryRange,
    required int extraCount,
  }) {
    final unclearCount = feedback
        .where((n) => n.outcome == NoteOutcome.unclearAudio)
        .length;
    final gradedCount = feedback.length - unclearCount;

    if (gradedCount == 0) {
      return 'The audio was too unclear to grade this take. Move closer to the microphone or lower background noise, then try again.';
    }

    if (retryRange == null) {
      if (unclearCount > 0) {
        return 'Every clearly heard note was on target at $tempoBpm BPM. Try another take in a quieter spot so all ${feedback.length} notes can be checked.';
      }
      final nextTempo = math.min(140, tempoBpm + 10);
      return 'Clean take at $tempoBpm BPM! Try stepping up to $nextTempo BPM or testing a harder melody.';
    }

    final (start, end) = retryRange;
    final hasWrongNote = feedback
        .sublist(start, end + 1)
        .any((n) => n.outcome == NoteOutcome.wrongNote);
    final hasTiming = feedback
        .sublist(start, end + 1)
        .any(
          (n) =>
              n.outcome == NoteOutcome.timingDrift ||
              n.outcome == NoteOutcome.pitchAndTimingDrift,
        );
    final hasPitch = feedback
        .sublist(start, end + 1)
        .any(
          (n) =>
              n.outcome == NoteOutcome.pitchDrift ||
              n.outcome == NoteOutcome.pitchAndTimingDrift,
        );

    final focus = switch ((hasWrongNote, hasTiming, hasPitch)) {
      (true, _, _) => 'check your fret placement and play the transition slowly',
      (false, true, true) =>
        'lock onto the metronome click and ease finger pressure so notes stay in tune',
      (false, true, false) => 'keep the gap between notes steady with the count-in',
      (false, false, true) =>
        'check finger pressure behind the fret to keep pitch centered',
      _ => 'practice those notes smoothly before speeding back up',
    };

    final extraNoteHint = extraCount > 0
        ? ' Mute unused strings to avoid stray plucks.'
        : '';

    return 'Slow down to $retryBpm BPM and retry notes ${start + 1}–${end + 1}: $focus.$extraNoteHint';
  }

  static String _capitalize(String text) {
    if (text.isEmpty) return text;
    return '${text[0].toUpperCase()}${text.substring(1)}';
  }
}
