import 'package:flutter/material.dart';

import 'exercises/exercise_repository.dart';
import 'pitchcraft_app.dart';
import 'practice/practice_progress_store.dart';
import 'tempo_preferences.dart';

void main() {
  runApp(
    PitchcraftApp(
      preferences: SqliteTempoPreferences(),
      exerciseRepository: AssetExerciseRepository(),
      progressStore: SqlitePracticeProgressStore(),
    ),
  );
}
