import 'dart:convert';

import 'package:flutter/services.dart';

import 'exercise_models.dart';

/// Loads bundled or injected guitar exercises for Melody Practice and Musical Detective.
abstract interface class ExerciseRepository {
  Future<List<Exercise>> loadAll();
}

/// Reads the bundled JSON exercise manifest and exercise files from Flutter assets.
class AssetExerciseRepository implements ExerciseRepository {
  AssetExerciseRepository({
    AssetBundle? bundle,
    this.manifestPath = 'assets/exercises/manifest.json',
  }) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  final String manifestPath;
  List<Exercise>? _cached;

  @override
  Future<List<Exercise>> loadAll() async {
    if (_cached case final existing?) {
      return existing;
    }

    final manifestText = await _bundle.loadString(manifestPath);
    final manifest = jsonDecode(manifestText) as Map<String, dynamic>;
    final paths = (manifest['exercises'] as List<dynamic>).cast<String>();

    final rawFiles = await Future.wait([
      for (final assetPath in paths) _bundle.loadString(assetPath),
    ]);
    final loaded = [
      for (final raw in rawFiles) Exercise.fromJsonString(raw),
    ];

    _cached = List<Exercise>.unmodifiable(loaded);
    return _cached!;
  }
}

/// Simple in-memory repository used in unit and widget tests.
class InMemoryExerciseRepository implements ExerciseRepository {
  const InMemoryExerciseRepository(this.exercises);

  final List<Exercise> exercises;

  @override
  Future<List<Exercise>> loadAll() async => List<Exercise>.unmodifiable(exercises);
}
