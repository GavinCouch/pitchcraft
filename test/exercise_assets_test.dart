import 'package:flutter_test/flutter_test.dart';
import 'package:pitchcraft/exercises/exercise_models.dart';
import 'package:pitchcraft/exercises/exercise_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('all bundled JSON exercises are valid and playable on standard guitar', () async {
    final repo = AssetExerciseRepository();
    final exercises = await repo.loadAll();

    expect(exercises.length, greaterThanOrEqualTo(5));
    final seenIds = <String>{};

    for (final exercise in exercises) {
      expect(seenIds.add(exercise.id), isTrue, reason: 'Duplicate ID: ${exercise.id}');
      expect(exercise.title.trim(), isNotEmpty);
      expect(exercise.source.trim(), isNotEmpty);
      expect(exercise.defaultTempoBpm, inInclusiveRange(50, 160));
      expect(exercise.countInBeats, greaterThanOrEqualTo(3));
      expect(exercise.notes, isNotEmpty);

      double previousBeat = -1;
      for (var i = 0; i < exercise.notes.length; i++) {
        final note = exercise.notes[i];
        expect(note.index, i, reason: '${exercise.id} note index mismatch');
        expect(
          note.startBeat,
          greaterThanOrEqualTo(previousBeat),
          reason: '${exercise.id} startBeat out of order at $i',
        );
        expect(note.durationBeats, greaterThan(0));
        previousBeat = note.startBeat;

        // Verify guitar string + fret matches MIDI and canonical note name.
        final expectedMidi = MusicTheory.guitarMidi(
          note.stringNumber,
          note.fret,
        );
        expect(
          note.midi,
          expectedMidi,
          reason:
              '${exercise.id} note $i (${note.note}) does not match S${note.stringNumber} F${note.fret}',
        );
        expect(
          note.note,
          MusicTheory.midiToNoteName(note.midi),
          reason: '${exercise.id} note $i name does not match MIDI ${note.midi}',
        );
        expect(note.hint, isNotNull);
        expect(note.hint!.trim(), isNotEmpty);
      }
    }
  });

  test('slicePassage rebases beats to zero and preserves rhythm gaps', () async {
    final repo = AssetExerciseRepository();
    final exercises = await repo.loadAll();
    final blues = exercises.firstWhere((e) => e.id == 'blues_box_riff');

    final sliced = blues.slicePassage(2, 5, retryBpm: 60);

    expect(sliced.notes.length, 4);
    expect(sliced.defaultTempoBpm, 60);
    expect(sliced.notes.first.startBeat, 0.0);
    // Original beat gap between note 2 (1.5) and note 3 (2.5) is 1.0 beat.
    expect(sliced.notes[1].startBeat, closeTo(1.0, 1e-9));
    // Original beat gap between note 2 (1.5) and note 4 (3.0) is 1.5 beats.
    expect(sliced.notes[2].startBeat, closeTo(1.5, 1e-9));
  });

  test('detectivePhrase slices cleanly to detectivePhraseLength', () async {
    final repo = AssetExerciseRepository();
    final exercises = await repo.loadAll();

    for (final exercise in exercises) {
      final phrase = exercise.detectivePhrase();
      expect(phrase.notes.length, exercise.detectivePhraseLength);
      expect(phrase.notes.first.startBeat, 0.0);
    }
  });
}
