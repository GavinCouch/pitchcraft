import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pitchcraft/exercises/exercise_repository.dart';
import 'package:pitchcraft/pitchcraft_app.dart';
import 'package:pitchcraft/practice/practice_progress_store.dart';
import 'package:pitchcraft/tempo_preferences.dart';

void main() {
  testWidgets(
    'melody practice evaluation, passage retry, and progress work at 2x text scale',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final exercises = (await tester.runAsync(
        () => AssetExerciseRepository().loadAll(),
      ))!;
      final progressStore = InMemoryPracticeProgressStore();
      await tester.pumpWidget(
        PitchcraftApp(
          preferences: _FakeTempoPreferences(80),
          exerciseRepository: InMemoryExerciseRepository(exercises),
          progressStore: progressStore,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Practice'));
      await tester.pumpAndSettle();

      // Bundled exercises loaded from JSON assets.
      final exerciseChip = find.widgetWithText(
        ChoiceChip,
        'Ode to Joy (Opening Phrase)',
      );
      await tester.scrollUntilVisible(exerciseChip.hitTestable(), 150);
      expect(exerciseChip, findsOneWidget);

      // Run realistic simulated evaluation.
      final reviewButton = find.text('View sample feedback');
      await tester.scrollUntilVisible(reviewButton.hitTestable(), 150);
      await tester.tap(reviewButton);
      await tester.pumpAndSettle();

      expect(find.text('Sample feedback'), findsOneWidget);
      // Realistic scenario diagnoses sharp pitch, wrong note, and unclear audio.
      final sharpFeedback = find.textContaining('Played 22 cents sharp');
      await tester.scrollUntilVisible(sharpFeedback.hitTestable(), 150);
      expect(sharpFeedback, findsOneWidget);

      // Launch slowed-down passage retry.
      final retryButton = find.text('Retry passage at 60 BPM');
      await tester.scrollUntilVisible(retryButton.hitTestable(), 150);
      await tester.tap(retryButton);
      await tester.pumpAndSettle();

      expect(find.text('Passage retry'), findsOneWidget);
      final cleanRetryButton = find.text('Check clean retry');
      await tester.scrollUntilVisible(cleanRetryButton.hitTestable(), 150);
      await tester.tap(cleanRetryButton);
      await tester.pumpAndSettle();

      final retryResult = find.text('Retry result');
      await tester.scrollUntilVisible(retryResult.hitTestable(), 150);
      expect(retryResult, findsOneWidget);

      // Progress was recorded locally for both melody practice and passage retry.
      final saved = await progressStore.loadRecent();
      expect(saved.length, 2);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Musical Detective supports replay, slow down, reveal note, and solving at 2x text scale',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final exercises = (await tester.runAsync(
        () => AssetExerciseRepository().loadAll(),
      ))!;
      final progressStore = InMemoryPracticeProgressStore();
      await tester.pumpWidget(
        PitchcraftApp(
          preferences: _FakeTempoPreferences(80),
          exerciseRepository: InMemoryExerciseRepository(exercises),
          progressStore: progressStore,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Practice'));
      await tester.pumpAndSettle();

      final detectiveButton = find.text('Open Musical Detective');
      await tester.scrollUntilVisible(detectiveButton.hitTestable(), 150);
      await tester.tap(detectiveButton);
      await tester.pumpAndSettle();

      expect(find.text('Musical Detective'), findsWidgets);

      final replayButton = find.text('Replay phrase');
      await tester.scrollUntilVisible(replayButton.hitTestable(), 150);
      await tester.tap(replayButton);
      await tester.pumpAndSettle();
      expect(find.text('Replay (1)'), findsOneWidget);

      final slowButton = find.text('Slow down');
      await tester.scrollUntilVisible(slowButton.hitTestable(), 150);
      await tester.tap(slowButton);
      await tester.pumpAndSettle();
      expect(find.text('Normal speed'), findsOneWidget);

      final revealButton = find.text('Reveal note');
      await tester.scrollUntilVisible(revealButton.hitTestable(), 150);
      await tester.tap(revealButton);
      await tester.pumpAndSettle();
      expect(find.textContaining('Hint:'), findsOneWidget);

      final simulateButton = find.text('Simulate guitar answer');
      await tester.scrollUntilVisible(simulateButton.hitTestable(), 150);
      await tester.tap(simulateButton);
      await tester.pumpAndSettle();

      final completeTitle = find.text('Phrase complete');
      await tester.scrollUntilVisible(completeTitle.hitTestable(), -150);
      expect(completeTitle, findsOneWidget);

      final saved = await progressStore.loadRecent();
      expect(saved.length, 1);
      expect(saved.first.mode, PracticeMode.musicalDetective);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    '120 BPM review highlights 100 BPM retry chip and survives storage errors',
    (tester) async {
      final exercises = (await tester.runAsync(
        () => AssetExerciseRepository().loadAll(),
      ))!;
      await tester.pumpWidget(
        PitchcraftApp(
          preferences: _FakeTempoPreferences(120),
          exerciseRepository: InMemoryExerciseRepository(exercises),
          progressStore: _FailingProgressStore(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Practice'));
      await tester.pumpAndSettle();

      final reviewButton = find.text('View sample feedback');
      await tester.scrollUntilVisible(reviewButton.hitTestable(), 150);
      await tester.tap(reviewButton);
      await tester.pumpAndSettle();

      // Even though progressStore threw, review screen still opened cleanly.
      expect(find.text('Sample feedback'), findsOneWidget);

      final chip100 = find.widgetWithText(ChoiceChip, '100 BPM');
      await tester.scrollUntilVisible(chip100.hitTestable(), 150);
      expect(tester.widget<ChoiceChip>(chip100).selected, isTrue);
      expect(find.text('Retry passage at 100 BPM'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

class _FailingProgressStore implements PracticeProgressStore {
  @override
  Future<List<PracticeAttemptRecord>> loadRecent({int limit = 10}) async =>
      const [];

  @override
  Future<void> recordAttempt(PracticeAttemptRecord record) async {
    throw StateError('Simulated SQLite write failure');
  }
}

class _FakeTempoPreferences implements TempoPreferences {
  _FakeTempoPreferences(this.tempo);

  int tempo;

  @override
  Future<int> load() async => tempo;

  @override
  Future<void> save(int value) async {
    tempo = value;
  }
}
