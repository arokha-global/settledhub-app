import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../storage/local_storage.dart';

/// Light / Dark / System choice, saved on the device like the website's theme switcher.
class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit({LocalStorage? storage}) : _storage = storage ?? LocalStorage(), super(ThemeMode.light);

  final LocalStorage _storage;

  Future<void> load() async {
    final String? saved;
    try {
      saved = await _storage.getTheme();
    } catch (_) {
      return;
    }
    final mode = ThemeMode.values.where((m) => m.name == saved).firstOrNull;
    if (mode != null && !isClosed) emit(mode);
  }

  Future<void> set(ThemeMode mode) async {
    emit(mode);
    try {
      await _storage.setTheme(mode.name);
    } catch (_) {}
  }
}
