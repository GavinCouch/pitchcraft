# Pitchcraft Shared Contracts & Musician Testing Guide

This document defines the shared data interfaces maintained by the Music & Practice Lead so **App/Product (Gavin)**, **Audio/ML (Aditya)**, and **Music/Practice (Eric)** can develop and test in parallel.

---

## 1. Bundled Exercise JSON Format (`schemaVersion: 1`)

Exercises live under `assets/exercises/*.json` and are indexed by `assets/exercises/manifest.json`.
All timing is stored in **beats** so a single exercise scales cleanly across any tempo (`60`–`140` BPM) and slowed-down passage retries.

```json
{
  "schemaVersion": 1,
  "id": "ode_to_joy_phrase",
  "title": "Ode to Joy (Opening Phrase)",
  "subtitle": "Stepwise melody across the top two strings",
  "source": "Public Domain (Ludwig van Beethoven)",
  "difficulty": "beginner",
  "instrument": "guitar_standard",
  "keySignature": "C major",
  "defaultTempoBpm": 80,
  "timeSignature": { "beatsPerBar": 4, "beatUnit": 4 },
  "countInBeats": 4,
  "detectivePhraseLength": 4,
  "notes": [
    {
      "index": 0,
      "note": "E4",
      "midi": 64,
      "startBeat": 0.0,
      "durationBeats": 1.0,
      "string": 1,
      "fret": 0,
      "hint": "Starts on the open high E string."
    }
  ]
}
```

### Validation Rules (enforced by `test/exercise_assets_test.dart`)
- Standard guitar tuning (`E2 A2 D3 G3 B3 E4`): `openMidi[string] + fret == midi`.
- `note` uses canonical sharp naming matching `MusicTheory.midiToNoteName(midi)`.
- `startBeat` values are non-decreasing; `durationBeats > 0`.
- Every exercise must be original or clearly licensed/public domain (`source`).

---

## 2. Flutter Platform-Channel Audio Interface (Aditya ↔ Eric)

Implemented in `lib/audio/audio_engine_interface.dart` (`PlatformChannelAudioEngine`).

### Channels
| Channel | Type | Purpose |
| --- | --- | --- |
| `com.gavincouch.pitchcraft/audio_control` | `MethodChannel` | `startListening({tempoBpm, countInBeats})`, `stopListening()` |
| `com.gavincouch.pitchcraft/pitch_frames` | `EventChannel` | Continuous real-time pitch stream for the Tuner |
| `com.gavincouch.pitchcraft/note_events` | `EventChannel` | Discrete detected guitar notes for Practice & Musical Detective |

### `PitchFrame` Map Payload
```json
{
  "timestampMs": 1240,
  "frequencyHz": 329.63,
  "detectedMidi": 64,
  "detectedNote": "E4",
  "centsOffset": -6,
  "confidence": 0.92,
  "signalRmsDb": -19.5
}
```
- If the mic input is silent or noisy, send `detectedMidi: null` and/or `confidence < 0.65`.

### `DetectedNoteEvent` Map Payload
```json
{
  "onsetMs": 758,
  "durationMs": 680,
  "detectedMidi": 64,
  "detectedNote": "E4",
  "centsOffset": 4,
  "confidence": 0.91,
  "peakRmsDb": -17.2
}
```
- `onsetMs` is measured in milliseconds **relative to beat `0.0`** (the exact instant the count-in ends).
- `centsOffset` is in `[-50, +50]` relative to `detectedMidi`.
- `confidence` is in `[0.0, 1.0]`. Anything below `EvaluationConfig.minConfidence` (`0.65`) is reported as **Signal unclear — not graded**.

---

## 3. Musician Testing & Threshold Calibration Checklist

When testing on real Android phones with guitarists (acoustic and electric):

1. **Quiet room baseline:**
   - Have 2–3 guitarists play *Open String Warm-Up* and *Ode to Joy* at `80 BPM`.
   - Record whether any clearly in-tune notes get flagged sharp/flat. If so, widen `EvaluationConfig.tuningToleranceCents` (default `15`, test `18–20`).
2. **Metronome-on capture test:**
   - Repeat with the phone speaker playing the metronome click.
   - Verify clicks do not emit high-confidence `DetectedNoteEvent`s. If false notes appear, raise `minConfidence` (default `0.65` → `0.72`) or coordinate onset gating with Aditya.
3. **Timing feel check:**
   - Check if beginners feel `±65 ms` (`timingToleranceMs`) is too harsh at `60–80 BPM`. Consider beginner tolerance `±80 ms` vs. intermediate `±60 ms`.
4. **Noisy room check:**
   - Test with conversation or fan noise nearby. Confirm the app reports **"Signal unclear — not graded"** instead of accusing the player of playing wrong notes.
5. **Passage retry & Musical Detective usability:**
   - Confirm players naturally find the passage bookmark toggles, slow-down tempo chips, and Musical Detective hints without verbal explanation.
