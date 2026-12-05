import 'package:flutter/material.dart';

import 'pitchcraft_app.dart';
import 'tempo_preferences.dart';

void main() {
  runApp(PitchcraftApp(preferences: SqliteTempoPreferences()));
}
