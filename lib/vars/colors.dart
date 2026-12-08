import 'package:flutter/foundation.dart';
import 'package:risala/design/tokens.dart';
import 'package:risala/main.dart';

// Colours live in `lib/design/tokens.dart` (see `RisalaPalette`). This file
// only keeps the selected theme, stored under the `myTheme` preference.

int _safeThemeIndex(int index) {
  if (index < 0 || index >= risalaPalettes.length) return 0;
  return index;
}

/// The single source of truth for the selected theme. `MaterialApp` listens
/// to it, so changing the value repaints the whole app.
final ValueNotifier<int> themeNotifier = ValueNotifier<int>(
  _safeThemeIndex(sharedPref.getInt('myTheme') ?? 0),
);

int get themeIndex => themeNotifier.value;

set themeIndex(int value) {
  final safeIndex = _safeThemeIndex(value);

  if (themeNotifier.value != safeIndex) {
    themeNotifier.value = safeIndex;
  }
}
