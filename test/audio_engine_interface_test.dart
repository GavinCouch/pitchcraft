import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pitchcraft/audio/audio_engine_interface.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('PitchFrame and DetectedNoteEvent handle native Kotlin numeric maps safely', () {
    final frame = PitchFrame.fromMap({
      'timestampMs': 1200,
      'frequencyHz': 329.63,
      'detectedMidi': 64.0, // numeric double from platform codec
      'centsOffset': -6.4,
      'confidence': 1.05, // slightly over 1.0 -> clamped
      'signalRmsDb': -19,
    });
    expect(frame.detectedMidi, 64);
    expect(frame.detectedNote, 'E4');
    expect(frame.centsOffset, -6);
    expect(frame.confidence, 1.0);
    expect(frame.isUncertain(), isFalse);

    final quietFrame = PitchFrame.fromMap({
      'timestampMs': 1250,
      'detectedMidi': null,
      'confidence': -0.2, // clamped to 0.0
    });
    expect(quietFrame.confidence, 0.0);
    expect(quietFrame.isUncertain(), isTrue);

    final event = DetectedNoteEvent.fromMap({
      'onsetMs': 750,
      'durationMs': 680,
      'detectedMidi': 66,
      'centsOffset': 12.6,
      'confidence': 0.91,
    });
    expect(event.detectedNote, 'F#4');
    expect(event.centsOffset, 13);
    expect(DetectedNoteEvent.fromMap(event.toMap()).detectedMidi, 66);
  });

  test('PlatformChannelAudioEngine invokes documented control methods', () async {
    final calls = <MethodCall>[];
    const channel = MethodChannel(PlatformChannelAudioEngine.controlChannelName);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return null;
        });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    final engine = PlatformChannelAudioEngine();
    await engine.startListening(tempoBpm: 90, countInBeats: 4);
    await engine.stopListening();

    expect(calls.length, 2);
    expect(calls[0].method, 'startListening');
    expect(calls[0].arguments, {'tempoBpm': 90, 'countInBeats': 4});
    expect(calls[1].method, 'stopListening');
  });
}
