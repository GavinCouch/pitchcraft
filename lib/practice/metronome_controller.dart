import 'dart:async';

import 'package:flutter/foundation.dart';

import '../exercises/exercise_models.dart';

enum MetronomePhase { idle, countingIn, playing, finished }

/// Manages the count-in and beat-by-beat visual metronome clock for a melody practice take.
class MetronomeController extends ChangeNotifier {
  MetronomeController({
    required this.exercise,
    required this._tempoBpm,
  });

  final Exercise exercise;
  int _tempoBpm;

  Timer? _timer;
  final Stopwatch _stopwatch = Stopwatch();

  MetronomePhase _phase = MetronomePhase.idle;
  int _countInBeat = 0;
  double _currentBeat = 0;
  int? _activeNoteIndex;

  int get tempoBpm => _tempoBpm;
  MetronomePhase get phase => _phase;
  int get countInBeat => _countInBeat;
  double get currentBeat => _currentBeat;
  int? get activeNoteIndex => _activeNoteIndex;

  bool get isRunning =>
      _phase == MetronomePhase.countingIn || _phase == MetronomePhase.playing;

  double get msPerBeat => 60000.0 / _tempoBpm;

  double get progress {
    if (_phase == MetronomePhase.finished) return 1.0;
    if (_phase != MetronomePhase.playing || exercise.totalBeats <= 0) return 0.0;
    return (_currentBeat / exercise.totalBeats).clamp(0.0, 1.0);
  }

  /// Current beat number inside the active bar (1-indexed), useful for visual pulse.
  int get beatInBar {
    final beatsPerBar = exercise.timeSignature.beatsPerBar;
    if (_phase == MetronomePhase.countingIn) {
      return _countInBeat.clamp(1, beatsPerBar);
    }
    if (_phase == MetronomePhase.playing) {
      return (_currentBeat.floor() % beatsPerBar) + 1;
    }
    return 1;
  }

  void updateTempo(int bpm) {
    if (bpm == _tempoBpm) return;
    _tempoBpm = bpm;
    if (isRunning) {
      stop();
    } else {
      notifyListeners();
    }
  }

  void start() {
    stop(notify: false);
    _phase = exercise.countInBeats > 0
        ? MetronomePhase.countingIn
        : MetronomePhase.playing;
    _countInBeat = 1;
    _currentBeat = 0;
    _activeNoteIndex = _phase == MetronomePhase.playing && exercise.notes.isNotEmpty
        ? 0
        : null;
    _stopwatch
      ..reset()
      ..start();
    notifyListeners();

    _timer = Timer.periodic(const Duration(milliseconds: 40), (_) {
      advanceToElapsedMs(_stopwatch.elapsedMilliseconds);
    });
  }

  /// Advances state deterministically to [elapsedMs] (also callable directly in tests).
  void advanceToElapsedMs(int elapsedMs) {
    final totalBeatsElapsed = elapsedMs / msPerBeat;

    if (totalBeatsElapsed < exercise.countInBeats) {
      final beat = totalBeatsElapsed.floor() + 1;
      if (_phase != MetronomePhase.countingIn || beat != _countInBeat) {
        _phase = MetronomePhase.countingIn;
        _countInBeat = beat;
        _activeNoteIndex = null;
        notifyListeners();
      }
      return;
    }

    final melodyBeat = totalBeatsElapsed - exercise.countInBeats;
    if (melodyBeat >= exercise.totalBeats) {
      _timer?.cancel();
      _timer = null;
      _stopwatch.stop();
      _phase = MetronomePhase.finished;
      _currentBeat = exercise.totalBeats;
      _activeNoteIndex = null;
      notifyListeners();
      return;
    }

    _phase = MetronomePhase.playing;
    _currentBeat = melodyBeat;
    _activeNoteIndex = _findNoteAtBeat(melodyBeat);
    notifyListeners();
  }

  void stop({bool notify = true}) {
    _timer?.cancel();
    _timer = null;
    _stopwatch
      ..stop()
      ..reset();
    _phase = MetronomePhase.idle;
    _countInBeat = 0;
    _currentBeat = 0;
    _activeNoteIndex = null;
    if (notify) notifyListeners();
  }

  int? _findNoteAtBeat(double beat) {
    for (var i = 0; i < exercise.notes.length; i++) {
      final n = exercise.notes[i];
      if (beat >= n.startBeat && beat < n.startBeat + n.durationBeats) {
        return i;
      }
    }
    return null;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _stopwatch.stop();
    super.dispose();
  }
}
