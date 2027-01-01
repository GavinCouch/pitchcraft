import 'package:flutter/services.dart';

import '../exercises/exercise_models.dart';

/// Real-time pitch frame emitted by the Android audio engine (for the Tuner & live monitoring).
class PitchFrame {
  const PitchFrame({
    required this.timestampMs,
    required this.frequencyHz,
    required this.detectedMidi,
    required this.detectedNote,
    required this.centsOffset,
    required this.confidence,
    required this.signalRmsDb,
  });

  factory PitchFrame.fromMap(Map<Object?, Object?> map) {
    final midi = (map['detectedMidi'] as num?)?.toInt();
    return PitchFrame(
      timestampMs: (map['timestampMs'] as num).toInt(),
      frequencyHz: (map['frequencyHz'] as num?)?.toDouble(),
      detectedMidi: midi,
      detectedNote:
          map['detectedNote'] as String? ??
          (midi != null ? MusicTheory.midiToNoteName(midi) : null),
      centsOffset: (map['centsOffset'] as num?)?.round() ?? 0,
      confidence: ((map['confidence'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        1.0,
      ),
      signalRmsDb: (map['signalRmsDb'] as num?)?.toDouble() ?? -60.0,
    );
  }

  final int timestampMs;
  final double? frequencyHz;
  final int? detectedMidi;
  final String? detectedNote;
  final int centsOffset;
  final double confidence;
  final double signalRmsDb;

  bool isUncertain({double minConfidence = 0.65}) =>
      detectedMidi == null || confidence < minConfidence;

  Map<String, dynamic> toMap() => {
    'timestampMs': timestampMs,
    'frequencyHz': frequencyHz,
    'detectedMidi': detectedMidi,
    'detectedNote': detectedNote,
    'centsOffset': centsOffset,
    'confidence': confidence,
    'signalRmsDb': signalRmsDb,
  };
}

/// Discrete detected guitar note event streamed from Kotlin AudioRecord + pitch/onset detector.
///
/// [onsetMs] is measured relative to beat 0.0 (immediately after the count-in finishes).
class DetectedNoteEvent {
  const DetectedNoteEvent({
    required this.onsetMs,
    required this.durationMs,
    required this.detectedMidi,
    required this.detectedNote,
    required this.centsOffset,
    required this.confidence,
    this.peakRmsDb = -18.0,
  });

  factory DetectedNoteEvent.fromMap(Map<Object?, Object?> map) {
    final midi = (map['detectedMidi'] as num).toInt();
    return DetectedNoteEvent(
      onsetMs: (map['onsetMs'] as num).toInt(),
      durationMs: (map['durationMs'] as num).toInt(),
      detectedMidi: midi,
      detectedNote:
          map['detectedNote'] as String? ?? MusicTheory.midiToNoteName(midi),
      centsOffset: (map['centsOffset'] as num).round(),
      confidence: ((map['confidence'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        1.0,
      ),
      peakRmsDb: (map['peakRmsDb'] as num?)?.toDouble() ?? -18.0,
    );
  }

  final int onsetMs;
  final int durationMs;
  final int detectedMidi;
  final String detectedNote;
  final int centsOffset;
  final double confidence;
  final double peakRmsDb;

  Map<String, dynamic> toMap() => {
    'onsetMs': onsetMs,
    'durationMs': durationMs,
    'detectedMidi': detectedMidi,
    'detectedNote': detectedNote,
    'centsOffset': centsOffset,
    'confidence': confidence,
    'peakRmsDb': peakRmsDb,
  };
}

/// Shared contract between Aditya's Android audio engine and Eric's practice/detective logic.
abstract interface class AudioEngine {
  Stream<PitchFrame> get pitchStream;
  Stream<DetectedNoteEvent> get noteEventStream;

  Future<void> startListening({
    required int tempoBpm,
    required int countInBeats,
  });

  Future<void> stopListening();
}

/// Flutter platform-channel client implementing [AudioEngine].
///
/// Channel names and map keys are documented in `docs/audio_and_exercise_contract.md`
/// so the Android Kotlin AudioRecord + ML layer can plug in with zero Dart refactors.
class PlatformChannelAudioEngine implements AudioEngine {
  PlatformChannelAudioEngine({
    MethodChannel? controlChannel,
    EventChannel? pitchChannel,
    EventChannel? noteChannel,
  }) : _controlChannel = controlChannel ?? const MethodChannel(controlChannelName),
       _pitchChannel = pitchChannel ?? const EventChannel(pitchEventChannelName),
       _noteChannel = noteChannel ?? const EventChannel(noteEventChannelName);

  static const controlChannelName = 'com.gavincouch.pitchcraft/audio_control';
  static const pitchEventChannelName = 'com.gavincouch.pitchcraft/pitch_frames';
  static const noteEventChannelName = 'com.gavincouch.pitchcraft/note_events';

  final MethodChannel _controlChannel;
  final EventChannel _pitchChannel;
  final EventChannel _noteChannel;

  @override
  Stream<PitchFrame> get pitchStream => _pitchChannel
      .receiveBroadcastStream()
      .map((event) => PitchFrame.fromMap(event as Map<Object?, Object?>));

  @override
  Stream<DetectedNoteEvent> get noteEventStream => _noteChannel
      .receiveBroadcastStream()
      .map((event) => DetectedNoteEvent.fromMap(event as Map<Object?, Object?>));

  @override
  Future<void> startListening({
    required int tempoBpm,
    required int countInBeats,
  }) async {
    await _controlChannel.invokeMethod<void>('startListening', {
      'tempoBpm': tempoBpm,
      'countInBeats': countInBeats,
    });
  }

  @override
  Future<void> stopListening() async {
    await _controlChannel.invokeMethod<void>('stopListening');
  }
}

/// Deterministic preview scenarios so Melody Practice can be tested before live mic capture lands.
enum SimulatedTakeScenario {
  realistic(
    'Realistic take',
    'Mix of in-tune notes, a late entry, a sharp note, a wrong fret, and one unclear mic frame.',
  ),
  clean(
    'Clean take',
    'Every note played accurately within timing and tuning tolerances.',
  ),
  rushed(
    'Rushed tempo',
    'Correct notes played progressively early ahead of the metronome.',
  ),
  noisyRoom(
    'Noisy room',
    'Several notes arrive with low audio confidence so Pitchcraft avoids false grades.',
  );

  const SimulatedTakeScenario(this.label, this.description);

  final String label;
  final String description;
}

/// Generates realistic [DetectedNoteEvent] lists for any [Exercise] and [tempoBpm].
abstract final class SimulatedAudioTakes {
  static List<DetectedNoteEvent> generate({
    required Exercise exercise,
    required int tempoBpm,
    required SimulatedTakeScenario scenario,
  }) {
    final events = <DetectedNoteEvent>[];
    final notes = exercise.notes;

    for (var i = 0; i < notes.length; i++) {
      final ref = notes[i];
      final targetMs = ref.expectedStartMs(tempoBpm);
      final durationMs = (ref.expectedDurationMs(tempoBpm) * 0.9).round();

      switch (scenario) {
        case SimulatedTakeScenario.clean:
          events.add(
            DetectedNoteEvent(
              onsetMs: targetMs + (i.isEven ? 8 : -10),
              durationMs: durationMs,
              detectedMidi: ref.midi,
              detectedNote: ref.note,
              centsOffset: i.isEven ? -4 : 5,
              confidence: 0.94,
            ),
          );

        case SimulatedTakeScenario.rushed:
          final rushOffset = i == 0 ? -15 : -(85 + i * 12);
          events.add(
            DetectedNoteEvent(
              onsetMs: (targetMs + rushOffset).clamp(0, 1 << 30),
              durationMs: durationMs,
              detectedMidi: ref.midi,
              detectedNote: ref.note,
              centsOffset: 4,
              confidence: 0.91,
            ),
          );

        case SimulatedTakeScenario.noisyRoom:
          final lowConf = i == 1 || i == 3 || i == 5;
          events.add(
            DetectedNoteEvent(
              onsetMs: targetMs + 14,
              durationMs: durationMs,
              detectedMidi: ref.midi,
              detectedNote: ref.note,
              centsOffset: lowConf ? -34 : 3,
              confidence: lowConf ? 0.38 : 0.89,
            ),
          );

        case SimulatedTakeScenario.realistic:
          if (i == 1) {
            // Started noticeably late.
            events.add(
              DetectedNoteEvent(
                onsetMs: targetMs + 115,
                durationMs: durationMs,
                detectedMidi: ref.midi,
                detectedNote: ref.note,
                centsOffset: 6,
                confidence: 0.92,
              ),
            );
          } else if (i == 2) {
            // Right note, squeezed sharp by 22 cents.
            events.add(
              DetectedNoteEvent(
                onsetMs: targetMs + 12,
                durationMs: durationMs,
                detectedMidi: ref.midi,
                detectedNote: ref.note,
                centsOffset: 22,
                confidence: 0.90,
              ),
            );
          } else if (i == 3 && notes.length >= 4) {
            // Wrong fret (1 semitone flat).
            final wrongMidi = ref.midi - 1;
            events.add(
              DetectedNoteEvent(
                onsetMs: targetMs + 18,
                durationMs: durationMs,
                detectedMidi: wrongMidi,
                detectedNote: MusicTheory.midiToNoteName(wrongMidi),
                centsOffset: -2,
                confidence: 0.91,
              ),
            );
          } else if (i == 5 && notes.length >= 6) {
            // Low-confidence frame (e.g. metronome click bleed) -> should NOT be blamed.
            events.add(
              DetectedNoteEvent(
                onsetMs: targetMs + 10,
                durationMs: (durationMs * 0.5).round(),
                detectedMidi: ref.midi,
                detectedNote: ref.note,
                centsOffset: -30,
                confidence: 0.41,
              ),
            );
          } else {
            events.add(
              DetectedNoteEvent(
                onsetMs: targetMs + 8,
                durationMs: durationMs,
                detectedMidi: ref.midi,
                detectedNote: ref.note,
                centsOffset: -3,
                confidence: 0.94,
              ),
            );
          }
      }
    }

    return events;
  }
}
