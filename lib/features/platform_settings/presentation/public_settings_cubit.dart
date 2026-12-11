import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/public_settings.dart';
import '../data/settings_repository.dart';

/// Holds the admin's module switches and maintenance mode. A failed refresh
/// keeps the last known settings, so a flaky network never hides modules.
class PublicSettingsCubit extends Cubit<PublicSettings> {
  PublicSettingsCubit({SettingsRepository? repository, PublicSettings initial = PublicSettings.defaults})
    : _repo = repository ?? SettingsRepository(),
      super(initial);

  final SettingsRepository _repo;
  int _request = 0;

  Future<void> load() async {
    final id = ++_request;
    try {
      final settings = await _repo.fetchPublic();
      if (id == _request && !isClosed) emit(settings);
    } catch (_) {}
  }
}

extension PublicSettingsContext on BuildContext {
  /// Current settings, or the defaults where no cubit is provided (isolated widget tests).
  PublicSettings get platformSettings {
    try {
      return watch<PublicSettingsCubit>().state;
    } catch (_) {
      return PublicSettings.defaults;
    }
  }

  bool moduleEnabled(PlatformModule m) => platformSettings.isEnabled(m);
}
