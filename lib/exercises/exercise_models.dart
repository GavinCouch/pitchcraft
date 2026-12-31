import 'dart:convert';
import 'dart:math' as math;

/// Music theory and standard-tuning guitar helpers shared across Pitchcraft.
abstract final class MusicTheory {
  static const List<String> _pitchClasses = [
    'C',
    'C#',
    'D',
    'D#',
    'E',
    'F',
    'F#',
    'G',
    'G#',
    'A',
    'A#',
    'B',
  ];

  /// Standard guitar tuning (E2 A2 D3 G3 B3 E4), keyed by string number (1 = high E, 6 = low E).
  static const Map<int, int> standardGuitarOpenMidi = {
    6: 40, // E2
    5: 45, // A2
    4: 50, // D3
    3: 55, // G3
    2: 59, // B3
    1: 64, // E4
  };

  /// Converts a MIDI note number (e.g. 64) to its canonical sharp note name (e.g. 'E4').
  static String midiToNoteName(int midi) {
    final pitchClass = _pitchClasses[((midi % 12) + 12) % 12];
    final octave = (midi ~/ 12) - 1;
    return '$pitchClass$octave';
  }

  /// Converts a MIDI note number to equal-temperament frequency in Hz (A4 = 440 Hz).
  static double midiToFrequencyHz(int midi) {
    return 440.0 * math.pow(2.0, (midi - 69) / 12.0);
  }

  /// Computes the expected MIDI note for a standard-tuned guitar string (1..6) and fret (>= 0).
  static int guitarMidi(int stringNumber, int fret) {
    final openMidi = standardGuitarOpenMidi[stringNumber];
    if (openMidi == null) {
      throw RangeError.range(stringNumber, 1, 6, 'stringNumber');
    }
    if (fret < 0 || fret > 24) {
      throw RangeError.range(fret, 0, 24, 'fret');
    }
    return openMidi + fret;
  }

  /// Human-readable guitar position label (e.g. 'String 1, open' or 'String 2, fret 3').
  static String formatGuitarPosition(int stringNumber, int fret) {
    return fret == 0
        ? 'String $stringNumber, open'
        : 'String $stringNumber, fret $fret';
  }

  /// Compact tab label (e.g. 'S1 open' or 'S2 F3').
  static String compactTab(int stringNumber, int fret) {
    return fret == 0 ? 'S$stringNumber open' : 'S$stringNumber F$fret';
  }
}

enum ExerciseDifficulty {
  beginner('Beginner'),
  intermediate('Intermediate');

  const ExerciseDifficulty(this.label);

  final String label;

  static ExerciseDifficulty fromJson(String value) {
    return switch (value.toLowerCase()) {
      'beginner' => ExerciseDifficulty.beginner,
      'intermediate' => ExerciseDifficulty.intermediate,
      _ => throw FormatException('Unknown exercise difficulty: $value'),
    };
  }
}

class TimeSignature {
  const TimeSignature({required this.beatsPerBar, required this.beatUnit});

  factory TimeSignature.fromJson(Map<String, dynamic> json) {
    return TimeSignature(
      beatsPerBar: json['beatsPerBar'] as int,
      beatUnit: json['beatUnit'] as int,
    );
  }

  final int beatsPerBar;
  final int beatUnit;

  String get label => '$beatsPerBar/$beatUnit';

  Map<String, dynamic> toJson() => {
    'beatsPerBar': beatsPerBar,
    'beatUnit': beatUnit,
  };
}

class ReferenceNote {
  const ReferenceNote({
    required this.index,
    required this.note,
    required this.midi,
    required this.startBeat,
    required this.durationBeats,
    required this.stringNumber,
    required this.fret,
    this.hint,
  });

  factory ReferenceNote.fromJson(Map<String, dynamic> json) {
    return ReferenceNote(
      index: json['index'] as int,
      note: json['note'] as String,
      midi: json['midi'] as int,
      startBeat: (json['startBeat'] as num).toDouble(),
      durationBeats: (json['durationBeats'] as num).toDouble(),
      stringNumber: json['string'] as int,
      fret: json['fret'] as int,
      hint: json['hint'] as String?,
    );
  }

  final int index;
  final String note;
  final int midi;
  final double startBeat;
  final double durationBeats;
  final int stringNumber;
  final int fret;
  final String? hint;

  double get frequencyHz => MusicTheory.midiToFrequencyHz(midi);

  String get guitarPosition =>
      MusicTheory.formatGuitarPosition(stringNumber, fret);

  String get compactTab => MusicTheory.compactTab(stringNumber, fret);

  /// Expected onset time in milliseconds after the count-in finishes, at [tempoBpm].
  int expectedStartMs(int tempoBpm) =>
      (startBeat * 60000.0 / tempoBpm).round();

  /// Expected note duration in milliseconds at [tempoBpm].
  int expectedDurationMs(int tempoBpm) =>
      (durationBeats * 60000.0 / tempoBpm).round();

  Map<String, dynamic> toJson() => {
    'index': index,
    'note': note,
    'midi': midi,
    'startBeat': startBeat,
    'durationBeats': durationBeats,
    'string': stringNumber,
    'fret': fret,
    if (hint != null) 'hint': hint,
  };
}

class Exercise {
  const Exercise({
    required this.schemaVersion,
    required this.id,
    required this.title,
    required this.subtitle,
    required this.source,
    required this.difficulty,
    required this.instrument,
    required this.keySignature,
    required this.defaultTempoBpm,
    required this.timeSignature,
    required this.countInBeats,
    required this.detectivePhraseLength,
    required this.notes,
  });

  factory Exercise.fromJson(Map<String, dynamic> json) {
    final rawNotes = json['notes'] as List<dynamic>;
    return Exercise(
      schemaVersion: json['schemaVersion'] as int? ?? 1,
      id: json['id'] as String,
      title: json['title'] as String,
      subtitle: json['subtitle'] as String? ?? '',
      source: json['source'] as String? ?? 'Original',
      difficulty: ExerciseDifficulty.fromJson(
        json['difficulty'] as String? ?? 'beginner',
      ),
      instrument: json['instrument'] as String? ?? 'guitar_standard',
      keySignature: json['keySignature'] as String? ?? 'C major',
      defaultTempoBpm: json['defaultTempoBpm'] as int,
      timeSignature: TimeSignature.fromJson(
        json['timeSignature'] as Map<String, dynamic>,
      ),
      countInBeats: json['countInBeats'] as int,
      detectivePhraseLength:
          json['detectivePhraseLength'] as int? ??
          math.min(4, rawNotes.length),
      notes: [
        for (final item in rawNotes)
          ReferenceNote.fromJson(item as Map<String, dynamic>),
      ],
    );
  }

  factory Exercise.fromJsonString(String rawJson) {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    return Exercise.fromJson(decoded);
  }

  final int schemaVersion;
  final String id;
  final String title;
  final String subtitle;
  final String source;
  final ExerciseDifficulty difficulty;
  final String instrument;
  final String keySignature;
  final int defaultTempoBpm;
  final TimeSignature timeSignature;
  final int countInBeats;
  final int detectivePhraseLength;
  final List<ReferenceNote> notes;

  double get totalBeats {
    if (notes.isEmpty) return 0;
    return notes.fold<double>(
      0,
      (maxEnd, note) => math.max(maxEnd, note.startBeat + note.durationBeats),
    );
  }

  int totalDurationMs(int tempoBpm) =>
      (totalBeats * 60000.0 / tempoBpm).round();

  /// Slices notes [startIndex..endIndexInclusive] into a standalone passage exercise
  /// with beat timing rebased to 0.0 for slow-down retries.
  Exercise slicePassage(
    int startIndex,
    int endIndexInclusive, {
    int? retryBpm,
  }) {
    if (startIndex < 0 ||
        endIndexInclusive >= notes.length ||
        startIndex > endIndexInclusive) {
      throw RangeError(
        'Invalid passage range [$startIndex..$endIndexInclusive] for ${notes.length} notes.',
      );
    }

    final sub = notes.sublist(startIndex, endIndexInclusive + 1);
    final offsetBeat = sub.first.startBeat;

    return Exercise(
      schemaVersion: schemaVersion,
      id: '${id}_passage_${startIndex + 1}_${endIndexInclusive + 1}',
      title: '$title (Notes ${startIndex + 1}–${endIndexInclusive + 1})',
      subtitle: 'Focused passage retry',
      source: source,
      difficulty: difficulty,
      instrument: instrument,
      keySignature: keySignature,
      defaultTempoBpm: retryBpm ?? math.max(60, defaultTempoBpm - 20),
      timeSignature: timeSignature,
      countInBeats: countInBeats,
      detectivePhraseLength: sub.length,
      notes: [
        for (var i = 0; i < sub.length; i++)
          ReferenceNote(
            index: i,
            note: sub[i].note,
            midi: sub[i].midi,
            startBeat: sub[i].startBeat - offsetBeat,
            durationBeats: sub[i].durationBeats,
            stringNumber: sub[i].stringNumber,
            fret: sub[i].fret,
            hint: sub[i].hint,
          ),
      ],
    );
  }

  /// Returns a short phrase slice sized for Musical Detective ear training.
  Exercise detectivePhrase() {
    final end = math.min(notes.length, math.max(1, detectivePhraseLength)) - 1;
    final sub = notes.sublist(0, end + 1);
    final offsetBeat = sub.first.startBeat;
    return Exercise(
      schemaVersion: schemaVersion,
      id: '${id}_detective',
      title: title,
      subtitle: subtitle,
      source: source,
      difficulty: difficulty,
      instrument: instrument,
      keySignature: keySignature,
      defaultTempoBpm: defaultTempoBpm,
      timeSignature: timeSignature,
      countInBeats: countInBeats,
      detectivePhraseLength: sub.length,
      notes: [
        for (var i = 0; i < sub.length; i++)
          ReferenceNote(
            index: i,
            note: sub[i].note,
            midi: sub[i].midi,
            startBeat: sub[i].startBeat - offsetBeat,
            durationBeats: sub[i].durationBeats,
            stringNumber: sub[i].stringNumber,
            fret: sub[i].fret,
            hint: sub[i].hint,
          ),
      ],
    );
  }

  Map<String, dynamic> toJson() => {
    'schemaVersion': schemaVersion,
    'id': id,
    'title': title,
    'subtitle': subtitle,
    'source': source,
    'difficulty': difficulty.name,
    'instrument': instrument,
    'keySignature': keySignature,
    'defaultTempoBpm': defaultTempoBpm,
    'timeSignature': timeSignature.toJson(),
    'countInBeats': countInBeats,
    'detectivePhraseLength': detectivePhraseLength,
    'notes': [for (final note in notes) note.toJson()],
  };
}
