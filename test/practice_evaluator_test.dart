import 'package:flutter_test/flutter_test.dart';
import 'package:pitchcraft/audio/audio_engine_interface.dart';
import 'package:pitchcraft/exercises/exercise_models.dart';
import 'package:pitchcraft/practice/metronome_controller.dart';
import 'package:pitchcraft/practice/practice_evaluator.dart';

Exercise _sampleExercise() {
  return const Exercise(
    schemaVersion: 1,
    id: 'test_melody',
    title: 'Test Melody',
    subtitle: 'Four quarter notes',
    source: 'Original',
    difficulty: ExerciseDifficulty.beginner,
    instrument: 'guitar_standard',
    keySignature: 'C major',
    defaultTempoBpm: 80,
    timeSignature: TimeSignature(beatsPerBar: 4, beatUnit: 4),
    countInBeats: 4,
    detectivePhraseLength: 4,
    notes: [
      ReferenceNote(
        index: 0,
        note: 'E4',
        midi: 64,
        startBeat: 0,
        durationBeats: 1,
        stringNumber: 1,
        fret: 0,
      ),
      ReferenceNote(
        index: 1,
        note: 'E4',
        midi: 64,
        startBeat: 1,
        durationBeats: 1,
        stringNumber: 1,
        fret: 0,
      ),
      ReferenceNote(
        index: 2,
        note: 'F4',
        midi: 65,
        startBeat: 2,
        durationBeats: 1,
        stringNumber: 1,
        fret: 1,
      ),
      ReferenceNote(
        index: 3,
        note: 'G4',
        midi: 67,
        startBeat: 3,
        durationBeats: 1,
        stringNumber: 1,
        fret: 3,
      ),
    ],
  );
}

void main() {
  const evaluator = PracticeEvaluator();

  test('clean take scores 100% on target with step-up tempo advice', () {
    final exercise = _sampleExercise();
    // 80 BPM -> 750 ms per beat
    final events = [
      const DetectedNoteEvent(
        onsetMs: 5,
        durationMs: 700,
        detectedMidi: 64,
        detectedNote: 'E4',
        centsOffset: -3,
        confidence: 0.95,
      ),
      const DetectedNoteEvent(
        onsetMs: 740,
        durationMs: 700,
        detectedMidi: 64,
        detectedNote: 'E4',
        centsOffset: 4,
        confidence: 0.93,
      ),
      const DetectedNoteEvent(
        onsetMs: 1515,
        durationMs: 700,
        detectedMidi: 65,
        detectedNote: 'F4',
        centsOffset: 10,
        confidence: 0.91,
      ),
      const DetectedNoteEvent(
        onsetMs: 2245,
        durationMs: 700,
        detectedMidi: 67,
        detectedNote: 'G4',
        centsOffset: -12,
        confidence: 0.90,
      ),
    ];

    final review = evaluator.evaluate(
      exercise: exercise,
      tempoBpm: 80,
      detectedEvents: events,
    );

    expect(review.onTargetCount, 4);
    expect(review.gradedCount, 4);
    expect(review.unclearCount, 0);
    expect(review.recommendedRetryRange, isNull);
    expect(review.nextStepAdvice, contains('90 BPM'));
  });

  test('distinguishes wrong note, pitch drift, timing drift, and unclear audio', () {
    final exercise = _sampleExercise();
    final events = [
      // Note 0: late + flat -> pitchAndTimingDrift
      const DetectedNoteEvent(
        onsetMs: 110,
        durationMs: 650,
        detectedMidi: 64,
        detectedNote: 'E4',
        centsOffset: -24,
        confidence: 0.91,
      ),
      // Note 1: right note, sharp -> pitchDrift
      const DetectedNoteEvent(
        onsetMs: 760,
        durationMs: 680,
        detectedMidi: 64,
        detectedNote: 'E4',
        centsOffset: 22,
        confidence: 0.92,
      ),
      // Note 2: wrong fret (F#4 instead of F4) -> wrongNote
      const DetectedNoteEvent(
        onsetMs: 1510,
        durationMs: 680,
        detectedMidi: 66,
        detectedNote: 'F#4',
        centsOffset: 0,
        confidence: 0.94,
      ),
      // Note 3: noisy / low-confidence -> unclearAudio (NOT graded)
      const DetectedNoteEvent(
        onsetMs: 2260,
        durationMs: 400,
        detectedMidi: 62,
        detectedNote: 'D4',
        centsOffset: -40,
        confidence: 0.35,
      ),
    ];

    final review = evaluator.evaluate(
      exercise: exercise,
      tempoBpm: 80,
      detectedEvents: events,
    );

    expect(review.noteFeedback[0].outcome, NoteOutcome.pitchAndTimingDrift);
    expect(review.noteFeedback[0].summary, contains('late'));
    expect(review.noteFeedback[0].summary, contains('24 cents flat'));

    expect(review.noteFeedback[1].outcome, NoteOutcome.pitchDrift);
    expect(review.noteFeedback[1].summary, contains('22 cents sharp'));

    expect(review.noteFeedback[2].outcome, NoteOutcome.wrongNote);
    expect(review.noteFeedback[2].summary, contains('Played F#4 instead of F4'));

    expect(review.noteFeedback[3].outcome, NoteOutcome.unclearAudio);
    expect(review.noteFeedback[3].isGraded, isFalse);
    expect(review.unclearCount, 1);
    expect(review.gradedCount, 3);
    expect(review.recommendedRetryRange, (0, 2));
  });

  test('low-confidence audio alone does not trigger a false passage retry', () {
    final exercise = _sampleExercise();
    final events = [
      const DetectedNoteEvent(
        onsetMs: 0,
        durationMs: 700,
        detectedMidi: 64,
        detectedNote: 'E4',
        centsOffset: 0,
        confidence: 0.95,
      ),
      const DetectedNoteEvent(
        onsetMs: 750,
        durationMs: 700,
        detectedMidi: 64,
        detectedNote: 'E4',
        centsOffset: -30,
        confidence: 0.40,
      ),
      const DetectedNoteEvent(
        onsetMs: 1500,
        durationMs: 700,
        detectedMidi: 65,
        detectedNote: 'F4',
        centsOffset: 0,
        confidence: 0.95,
      ),
      const DetectedNoteEvent(
        onsetMs: 2250,
        durationMs: 700,
        detectedMidi: 67,
        detectedNote: 'G4',
        centsOffset: 0,
        confidence: 0.95,
      ),
    ];

    final review = evaluator.evaluate(
      exercise: exercise,
      tempoBpm: 80,
      detectedEvents: events,
    );

    expect(review.unclearCount, 1);
    expect(review.onTargetCount, 3);
    expect(review.gradedCount, 3);
    expect(review.recommendedRetryRange, isNull);
    expect(review.nextStepAdvice, contains('quieter spot'));
  });

  test('monotonic DP alignment keeps later notes aligned when a middle note is skipped', () {
    final exercise = _sampleExercise();
    // 120 BPM -> 500 ms per beat (beats at 0, 500, 1000, 1500).
    // Player skips beat 1 (500 ms), plays beat 2 slightly early (970 ms), and hits beat 3 (1500 ms).
    final events = [
      const DetectedNoteEvent(
        onsetMs: 0,
        durationMs: 450,
        detectedMidi: 64,
        detectedNote: 'E4',
        centsOffset: 0,
        confidence: 0.95,
      ),
      const DetectedNoteEvent(
        onsetMs: 970,
        durationMs: 450,
        detectedMidi: 65,
        detectedNote: 'F4',
        centsOffset: 0,
        confidence: 0.95,
      ),
      const DetectedNoteEvent(
        onsetMs: 1505,
        durationMs: 450,
        detectedMidi: 67,
        detectedNote: 'G4',
        centsOffset: 2,
        confidence: 0.95,
      ),
    ];

    final review = evaluator.evaluate(
      exercise: exercise,
      tempoBpm: 120,
      detectedEvents: events,
    );

    expect(review.noteFeedback[0].outcome, NoteOutcome.onTarget);
    expect(review.noteFeedback[1].outcome, NoteOutcome.missed);
    expect(review.noteFeedback[2].outcome, NoteOutcome.onTarget);
    expect(review.noteFeedback[3].outcome, NoteOutcome.onTarget);
  });

  test('stray ghost plucks are reported in extraNotes without breaking matches', () {
    final exercise = _sampleExercise();
    final events = [
      const DetectedNoteEvent(
        onsetMs: 0,
        durationMs: 650,
        detectedMidi: 64,
        detectedNote: 'E4',
        centsOffset: 0,
        confidence: 0.95,
      ),
      // Extra accidental open-string pluck halfway between beat 0 and beat 1.
      const DetectedNoteEvent(
        onsetMs: 380,
        durationMs: 120,
        detectedMidi: 59,
        detectedNote: 'B3',
        centsOffset: 0,
        confidence: 0.85,
      ),
      const DetectedNoteEvent(
        onsetMs: 750,
        durationMs: 650,
        detectedMidi: 64,
        detectedNote: 'E4',
        centsOffset: 0,
        confidence: 0.95,
      ),
      const DetectedNoteEvent(
        onsetMs: 1500,
        durationMs: 650,
        detectedMidi: 65,
        detectedNote: 'F4',
        centsOffset: 0,
        confidence: 0.95,
      ),
      const DetectedNoteEvent(
        onsetMs: 2250,
        durationMs: 650,
        detectedMidi: 67,
        detectedNote: 'G4',
        centsOffset: 0,
        confidence: 0.95,
      ),
    ];

    final review = evaluator.evaluate(
      exercise: exercise,
      tempoBpm: 80,
      detectedEvents: events,
    );

    expect(review.onTargetCount, 4);
    expect(review.extraNotes.length, 1);
    expect(review.extraNotes.first.detectedNote, 'B3');
  });

  test('MetronomeController steps cleanly through count-in, active notes, and finish', () {
    final exercise = _sampleExercise(); // 4 count-in beats + 4 melody beats
    final controller = MetronomeController(exercise: exercise, tempoBpm: 120);
    // At 120 BPM, each beat is 500 ms.
    addTearDown(controller.dispose);

    controller.advanceToElapsedMs(0);
    expect(controller.phase, MetronomePhase.countingIn);
    expect(controller.countInBeat, 1);
    expect(controller.activeNoteIndex, isNull);

    controller.advanceToElapsedMs(1600); // Beat 4 of count-in
    expect(controller.phase, MetronomePhase.countingIn);
    expect(controller.countInBeat, 4);

    controller.advanceToElapsedMs(2050); // Beat 0.1 of melody -> note 0
    expect(controller.phase, MetronomePhase.playing);
    expect(controller.activeNoteIndex, 0);

    controller.advanceToElapsedMs(3100); // Beat 2.2 of melody -> note 2
    expect(controller.activeNoteIndex, 2);

    controller.advanceToElapsedMs(4050); // Past total 8 beats -> finished
    expect(controller.phase, MetronomePhase.finished);
    expect(controller.progress, 1.0);
  });

  test('PracticeEvaluator rejects non-positive tempo and handles empty notes', () {
    final exercise = _sampleExercise();
    expect(
      () => evaluator.evaluate(
        exercise: exercise,
        tempoBpm: 0,
        detectedEvents: const [],
      ),
      throwsArgumentError,
    );

    const emptyExercise = Exercise(
      schemaVersion: 1,
      id: 'empty',
      title: 'Empty',
      subtitle: '',
      source: 'Original',
      difficulty: ExerciseDifficulty.beginner,
      instrument: 'guitar_standard',
      keySignature: 'C major',
      defaultTempoBpm: 80,
      timeSignature: TimeSignature(beatsPerBar: 4, beatUnit: 4),
      countInBeats: 4,
      detectivePhraseLength: 0,
      notes: [],
    );

    final review = evaluator.evaluate(
      exercise: emptyExercise,
      tempoBpm: 80,
      detectedEvents: const [],
    );
    expect(review.noteFeedback, isEmpty);
    expect(review.nextStepAdvice, contains('no reference notes'));
  });
}
