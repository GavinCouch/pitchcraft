import 'package:flutter/material.dart';

ThemeData pitchcraftTheme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final base = ColorScheme.fromSeed(
    seedColor: const Color(0xFF682886),
    brightness: brightness,
  );
  final colors = base.copyWith(
    primary: isDark ? const Color(0xFFEAB6FC) : const Color(0xFF61267D),
    surface: isDark ? const Color(0xFF19131D) : const Color(0xFFFFFAF7),
  );

  return ThemeData(
    colorScheme: colors,
    appBarTheme: const AppBarTheme(scrolledUnderElevation: 0),
    cardTheme: CardThemeData(
      color: colors.surfaceContainerLow,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
  );
}

class PitchcraftMark extends StatelessWidget {
  const PitchcraftMark({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFFF4E8F8),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Image.asset(
          'assets/pitchcraft-app-symbol.png',
          width: 30,
          height: 30,
          excludeFromSemantics: true,
        ),
      ),
    );
  }
}
