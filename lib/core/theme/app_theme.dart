import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  static const Color gainGreen = Color(0xFF16A34A);
  static const Color lossRed = Color(0xFFDC2626);

  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF1E3A5F),
        brightness: Brightness.light,
      ),
    );

    return base.copyWith(
      appBarTheme: const AppBarTheme(centerTitle: false, elevation: 0),
      navigationBarTheme: NavigationBarThemeData(
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        height: 64,
        indicatorColor: base.colorScheme.primaryContainer,
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
        isDense: true,
      ),
      listTileTheme: const ListTileThemeData(
        dense: true,
        visualDensity: VisualDensity.compact,
      ),
    );
  }

  static TextStyle tabularNums(BuildContext context, TextStyle? base) {
    return (base ?? Theme.of(context).textTheme.bodyMedium!).copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }
}
