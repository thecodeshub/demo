import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'customer_providers.dart';

/// Persists light/dark theme mode preference across app restarts.
class ThemeModeNotifier extends Notifier<ThemeMode> {
  static const String _storageKey = 'theme_mode_preference_v1';

  @override
  ThemeMode build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final saved = prefs?.getString(_storageKey);
    return _decode(saved);
  }

  void toggle(Brightness currentBrightness) {
    final next =
        currentBrightness == Brightness.dark ? ThemeMode.light : ThemeMode.dark;
    setThemeMode(next);
  }

  void setThemeMode(ThemeMode mode) {
    state = mode;
    final prefs = ref.read(sharedPreferencesProvider);
    if (prefs != null) {
      unawaited(prefs.setString(_storageKey, mode.name));
    } else {
      unawaited(
        SharedPreferences.getInstance()
            .then((p) => p.setString(_storageKey, mode.name)),
      );
    }
  }

  static ThemeMode _decode(String? value) {
    return switch (value) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

