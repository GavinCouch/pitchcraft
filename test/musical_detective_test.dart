import 'package:flutter_test/flutter_test.dart';
import 'package:pitchcraft/audio/audio_engine_interface.dart';
import 'package:pitchcraft/detective/musical_detective_controller.dart';
import 'package:pitchcraft/exercises/exercise_models.dart';

Exercise _detectiveExercise() {
  return const Exercise(
    schemaVersion: 1,
    id: 'detective_test',
    title: 'Detective Phrase',
    subtitle: 'Short test phrase',
    source: 'Original',
    difficulty: ExerciseDifficulty.beginner,
    instrument: 'guitar_standard',
    keySignature: 'C major',
    defaultTempoBpm: 80,
    timeSignature: TimeSignature(beatsPerBar: 4, beatUnit: 4),
    countInBeats: 4,
    detectivePhraseLength: 3,
    notes: [
      ReferenceNote(
        index: 0,
        note: 'E4',
        midi: 64,
        startBeat: 0,
        durationBeats: 1,
        stringNumber: 1,
        fret: 0,
        hint: 'Open high E',
      ),
      ReferenceNote(
        index: 1,
        note: 'F4',
        midi: 65,
        startBeat: 1,
        durationBeats: 1,
        stringNumber: 1,
        fret: 1,
        hint: '1st fret on string 1',
      ),
      ReferenceNote(
        index: 2,
        note: 'G4',
        midi: 67,
        startBeat: 2,
        durationBeats: 1,
        stringNumber: 1,
        fret: 3,
        hint: '3rd fret on string 1',
      ),
      ReferenceNote(
        index: 3,
        note: 'E4',
        midi: 64,
        startBeat: 3,
        durationBeats: 1,
        stringNumber: 1,
        fret: 0,
      ),
    ],
  );
}

void main() {
  test('supports replay, slow-down toggle, and revealing notes with hints', () {
    final controller = MusicalDetectiveController(
      sourceExercise: _detectiveExercise(),
      baseTempoBpm: 80,
    );
    addTearDown(controller.dispose);

    expect(controller.phrase.notes.length, 3);
    expect(controller.activeTempoBpm, 80);

    controller.replayPhrase();
    expect(controller.replayCount, 1);

    controller.toggleSlowDown();
    expect(controller.slowedDown, isTrue);
    expect(controller.activeTempoBpm, 56);

    final revealed = controller.revealNextNote();
    expect(revealed?.note, 'E4');
    expect(controller.revealedIndices, contains(0));
    expect(controller.activeHint, 'Open high E');
    expect(controller.activeSlotIndex, 1);
  });

  test('gives higher/lower ear-training clues and ignores unclear audio', () {
    final controller = MusicalDetectiveController(
      sourceExercise: _detectiveExercise(),
      baseTempoBpm: 80,
    );
    addTearDown(controller.dispose);

    // Unclear mic input should not solve or falsely penalize.
    final noisy = controller.submitSingleNote(midi: 64, confidence: 0.40);
    expect(noisy.outcome, DetectiveGuessOutcome.unclearAudio);
    expect(controller.solvedIndices, isEmpty);

    // Too low guess
    final low = controller.submitSingleNote(midi: 62);
    expect(low.outcome, DetectiveGuessOutcome.tooLow);
    expect(low.message, contains('too low'));

    // Too high guess
    final high = controller.submitSingleNote(midi: 67);
    expect(high.outcome, DetectiveGuessOutcome.tooHigh);
    expect(high.message, contains('too high'));

    // Exact match locks in slot 0 and moves to slot 1
    final match = controller.submitSingleNote(midi: 64);
    expect(match.outcome, DetectiveGuessOutcome.matched);
    expect(controller.solvedIndices, contains(0));
    expect(controller.activeSlotIndex, 1);
  });

  test('submitPlayedTake matches clear notes while skipping noisy frames', () {
    final controller = MusicalDetectiveController(
      sourceExercise: _detectiveExercise(),
      baseTempoBpm: 80,
    );
    addTearDown(controller.dispose);

    final newlySolved = controller.submitPlayedTake(const [
      DetectedNoteEvent(
        onsetMs: 0,
        durationMs: 700,
        detectedMidi: 64,
        detectedNote: 'E4',
        centsOffset: 2,
        confidence: 0.92,
      ),
      DetectedNoteEvent(
        onsetMs: 750,
        durationMs: 700,
        detectedMidi: 65,
        detectedNote: 'F4',
        centsOffset: 0,
        confidence: 0.35, // unclear -> skipped
      ),
      DetectedNoteEvent(
        onsetMs: 1500,
        durationMs: 700,
        detectedMidi: 67,
        detectedNote: 'G4',
        centsOffset: -4,
        confidence: 0.90,
      ),
    ]);

    expect(newlySolved, 2);
    expect(controller.solvedIndices, {0, 2});
    expect(controller.isComplete, isFalse);
    expect(controller.activeSlotIndex, 1);

    // Solving remaining note completes puzzle.
    controller.submitSingleNote(midi: 65);
    expect(controller.isComplete, isTrue);
    expect(controller.solvedByEarCount, 3);
  });

  test('submitPlayedTake handles single-note follow-up plucks for remaining slots', () {
    final controller = MusicalDetectiveController(
      sourceExercise: _detectiveExercise(),
      baseTempoBpm: 80,
    );
    addTearDown(controller.dispose);

    // First note already solved; next unknown slot is index 1 (F4 = MIDI 65).
    controller.submitSingleNote(midi: 64);
    expect(controller.activeSlotIndex, 1);

    final solved = controller.submitPlayedTake(const [
      DetectedNoteEvent(
        onsetMs: 50,
        durationMs: 500,
        detectedMidi: 65,
        detectedNote: 'F4',
        centsOffset: 0,
        confidence: 0.93,
      ),
    ]);

    expect(solved, 1);
    expect(controller.solvedIndices, {0, 1});
    expect(controller.activeSlotIndex, 2);
  });
}
