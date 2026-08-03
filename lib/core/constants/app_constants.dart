import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart';

class AppConstants {
  AppConstants._();

  static final Decimal startingBalance = Decimal.fromInt(100000);

  /// Normal mock feed: one random symbol every 200 ms (~5 ticks/sec).
  static const normalTickMs = 200;

  /// Stress mock feed: all 10 symbols every 50 ms (~20 ticks/sec).
  /// Used only when [stressModeEnabled] is true to load-test live price UI.
  static const stressTickMs = 50;

  /// When false, the Market speed toggle is hidden and stress mode cannot run.
  /// Defaults to debug builds only so release users never hit the high tick rate.
  static const stressModeEnabled = kDebugMode;

  static const flashDurationMs = 300;
}
