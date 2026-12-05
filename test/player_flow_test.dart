import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pitchcraft/pitchcraft_app.dart';
import 'package:pitchcraft/tempo_preferences.dart';

void main() {
  testWidgets('tuner selection survives opening the practice review', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(PitchcraftApp(preferences: _TestPreferences()));
    await tester.pumpAndSettle();

    final string = find.widgetWithText(ChoiceChip, 'D3');
    await tester.scrollUntilVisible(string.hitTestable(), 150);
    await tester.tap(string);
    await tester.pumpAndSettle();
    expect(tester.widget<ChoiceChip>(string).selected, isTrue);

    await tester.tap(find.text('Practice'));
    await tester.pumpAndSettle();
    final reviewButton = find.text('View sample feedback');
    await tester.scrollUntilVisible(reviewButton.hitTestable(), 150);
    await tester.tap(reviewButton);
    await tester.pumpAndSettle();
    expect(find.text('Sample feedback'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tune'));
    await tester.pumpAndSettle();
    expect(tester.widget<ChoiceChip>(string).selected, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the practice screen uses the saved starting tempo', (
    tester,
  ) async {
    final preferences = _TestPreferences(initialTempo: 60);
    await tester.pumpWidget(PitchcraftApp(preferences: preferences));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Practice'));
    await tester.pumpAndSettle();
    expect(find.text('Your starting tempo is 60 BPM.'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, '100 BPM'));
    await tester.pumpAndSettle();
    expect(preferences.lastSavedTempo, 100);

    await tester.tap(find.text('Practice'));
    await tester.pumpAndSettle();
    expect(find.text('Your starting tempo is 100 BPM.'), findsOneWidget);
  });
}

class _TestPreferences implements TempoPreferences {
  _TestPreferences({this.initialTempo = defaultPracticeTempo});

  final int initialTempo;
  int? lastSavedTempo;

  @override
  Future<int> load() async => initialTempo;

  @override
  Future<void> save(int tempo) async {
    lastSavedTempo = tempo;
  }
}
