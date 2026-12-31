import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../audio/audio_engine_interface.dart';
import '../exercises/exercise_models.dart';

enum DetectiveGuessOutcome {
  matched,
  tooLow,
  tooHigh,
  unclearAudio,
  alreadyComplete,
}

class DetectiveGuessResult {
  const DetectiveGuessResult({
    required this.outcome,
    required this.message,
    this.slotIndex,
    this.semitoneDelta,
  });

  final DetectiveGuessOutcome outcome;
  final String message;
  final int? slotIndex;
  final int? semitoneDelta;
}

/// State controller for "Musical Detective": listen to a short phrase and find its
/// notes by ear, with replay, slow-down, and reveal-a-note support.
class MusicalDetectiveController extends ChangeNotifier {
  MusicalDetectiveController({
    required Exercise sourceExercise,
    required this.baseTempoBpm,
    this.minConfidence = 0.65,
  }) : phrase = sourceExercise.detectivePhrase() {
    _statusMessage =
        'Listen to the ${phrase.notes.length}-note phrase and find each note by ear.';
  }

  final Exercise phrase;
  final double minConfidence;
  final int baseTempoBpm;

  bool _slowedDown = false;
  int _replayCount = 0;
  final Set<int> _solvedIndices = <int>{};
  final Set<int> _revealedIndices = <int>{};
  String _statusMessage = '';
  String? _activeHint;

  bool get slowedDown => _slowedDown;
  int get replayCount => _replayCount;
  String get statusMessage => _statusMessage;
  String? get activeHint => _activeHint;

  int get activeTempoBpm => _slowedDown
      ? math.max(50, (baseTempoBpm * 0.7).round())
      : baseTempoBpm;

  Set<int> get solvedIndices => Set<int>.unmodifiable(_solvedIndices);
  Set<int> get revealedIndices => Set<int>.unmodifiable(_revealedIndices);

  bool isKnown(int index) =>
      _solvedIndices.contains(index) || _revealedIndices.contains(index);

  int get knownCount =>
      [for (var i = 0; i < phrase.notes.length; i++) if (isKnown(i)) i].length;

  int get solvedByEarCount => _solvedIndices.length;

  bool get isComplete => knownCount == phrase.notes.length;

  /// Index of the next hidden note waiting to be found, or null if complete.
  int? get activeSlotIndex {
    for (var i = 0; i < phrase.notes.length; i++) {
      if (!isKnown(i)) return i;
    }
    return null;
  }

  /// Sorted candidate MIDI notes covering the mystery phrase plus nearby decoys
  /// so players can test ear-training guesses even before live microphone capture.
  List<int> get candidateMidis {
    final midis = <int>{for (final note in phrase.notes) note.midi};
    final minMidi = midis.reduce(math.min);
    final maxMidi = midis.reduce(math.max);
    // Add nearby guitar-playable decoys without cluttering the UI.
    for (final candidate in [minMidi - 2, minMidi - 1, minMidi + 1, maxMidi + 1, maxMidi + 2]) {
      if (candidate >= 40 && candidate <= 76) {
        midis.add(candidate);
      }
      if (midis.length >= 7) break;
    }
    final sorted = midis.toList()..sort();
    return List<int>.unmodifiable(sorted);
  }

  void replayPhrase() {
    _replayCount++;
    final speedLabel = _slowedDown ? 'slowed down' : 'normal speed';
    _statusMessage =
        'Replayed ${phrase.notes.length}-note phrase at $activeTempoBpm BPM ($speedLabel, replay #$_replayCount).';
    notifyListeners();
  }

  void toggleSlowDown() {
    _slowedDown = !_slowedDown;
    _statusMessage = _slowedDown
        ? 'Slowed phrase down to $activeTempoBpm BPM for closer listening.'
        : 'Restored phrase speed to $activeTempoBpm BPM.';
    notifyListeners();
  }

  /// Reveals the next hidden note along with its guitar position and bundled JSON hint.
  ReferenceNote? revealNextNote() {
    final target = activeSlotIndex;
    if (target == null) return null;

    _revealedIndices.add(target);
    final ref = phrase.notes[target];
    _activeHint = ref.hint ?? '${ref.note} (${ref.guitarPosition})';
    _statusMessage =
        'Revealed note ${target + 1}: ${ref.note} (${ref.compactTab}).';
    notifyListeners();
    return ref;
  }

  /// Evaluates a single guessed/detected note against the current hidden slot.
  DetectiveGuessResult submitSingleNote({
    required int midi,
    double confidence = 1.0,
    int? slotIndex,
  }) {
    final target = slotIndex ?? activeSlotIndex;
    if (target == null) {
      const result = DetectiveGuessResult(
        outcome: DetectiveGuessOutcome.alreadyComplete,
        message: 'Every note in this phrase has already been found.',
      );
      _statusMessage = result.message;
      notifyListeners();
      return result;
    }

    if (confidence < minConfidence) {
      final result = DetectiveGuessResult(
        outcome: DetectiveGuessOutcome.unclearAudio,
        slotIndex: target,
        message:
            'Audio signal was unclear for note ${target + 1}. Play it cleanly and try again.',
      );
      _statusMessage = result.message;
      notifyListeners();
      return result;
    }

    final expected = phrase.notes[target];
    final delta = midi - expected.midi;
    final guessedName = MusicTheory.midiToNoteName(midi);

    if (delta == 0) {
      _solvedIndices.add(target);
      _revealedIndices.remove(target);
      _activeHint = expected.hint;
      final doneSuffix = isComplete
          ? ' Phrase solved ($solvedByEarCount/${phrase.notes.length} by ear)!'
          : '';
      final result = DetectiveGuessResult(
        outcome: DetectiveGuessOutcome.matched,
        slotIndex: target,
        semitoneDelta: 0,
        message:
            'Found note ${target + 1}: ${expected.note} (${expected.compactTab})!$doneSuffix',
      );
      _statusMessage = result.message;
      notifyListeners();
      return result;
    }

    final absDiff = delta.abs();
    final stepWord = absDiff == 1 ? 'half-step' : 'semitones';
    final result = delta < 0
        ? DetectiveGuessResult(
            outcome: DetectiveGuessOutcome.tooLow,
            slotIndex: target,
            semitoneDelta: delta,
            message:
                '$guessedName is too low for note ${target + 1} ($absDiff $stepWord below target). Try higher.',
          )
        : DetectiveGuessResult(
            outcome: DetectiveGuessOutcome.tooHigh,
            slotIndex: target,
            semitoneDelta: delta,
            message:
                '$guessedName is too high for note ${target + 1} ($absDiff $stepWord above target). Try lower.',
          );

    _statusMessage = result.message;
    notifyListeners();
    return result;
  }

  /// Evaluates a full sequence of [DetectedNoteEvent]s (e.g. from Aditya's audio stream)
  /// against the phrase, locking in every clearly heard note that matches its slot.
  int submitPlayedTake(List<DetectedNoteEvent> events) {
    if (events.isEmpty || isComplete) return 0;

    final sorted = List<DetectedNoteEvent>.of(events)
      ..sort((a, b) => a.onsetMs.compareTo(b.onsetMs));

    // If the player plucked a single note to test the next unknown slot, grade it directly.
    if (sorted.length == 1 && activeSlotIndex != null) {
      final result = submitSingleNote(
        midi: sorted.first.detectedMidi,
        confidence: sorted.first.confidence,
      );
      return result.outcome == DetectiveGuessOutcome.matched ? 1 : 0;
    }

    var newlySolved = 0;
    var unclearSkipped = 0;
    final count = math.min(phrase.notes.length, sorted.length);

    for (var i = 0; i < count; i++) {
      if (isKnown(i)) continue;
      final ev = sorted[i];
      if (ev.confidence < minConfidence) {
        unclearSkipped++;
        continue;
      }
      if (ev.detectedMidi == phrase.notes[i].midi) {
        _solvedIndices.add(i);
        newlySolved++;
      }
    }

    if (isComplete) {
      _statusMessage =
          'Solved the whole phrase! $solvedByEarCount/${phrase.notes.length} notes found by ear.';
    } else if (newlySolved > 0) {
      final unclearNote = unclearSkipped > 0
          ? ' ($unclearSkipped unclear frame${unclearSkipped == 1 ? '' : 's'} ignored)'
          : '';
      _statusMessage =
          'Matched $newlySolved new note${newlySolved == 1 ? '' : 's'} by ear$unclearNote. Keep listening for the rest!';
    } else if (unclearSkipped > 0) {
      _statusMessage =
          'Audio was too noisy to confirm notes. Replay slower or try in a quieter room.';
    } else {
      _statusMessage =
          'No new notes matched yet — try slowing the phrase down or revealing a hint.';
    }

    notifyListeners();
    return newlySolved;
  }

  void reset() {
    _slowedDown = false;
    _replayCount = 0;
    _solvedIndices.clear();
    _revealedIndices.clear();
    _activeHint = null;
    _statusMessage =
        'Listen to the ${phrase.notes.length}-note phrase and find each note by ear.';
    notifyListeners();
  }
}
