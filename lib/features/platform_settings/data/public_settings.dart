import 'package:equatable/equatable.dart';

import '../../../core/network/json.dart';

/// The backend's PLATFORM_MODULES (src/settings/settings.constants.ts) and the
/// app paths each one owns (the website's MODULE_PATHS).
enum PlatformModule {
  accommodation('accommodation', ['/accommodation']),
  jobs('jobs', ['/jobs']),
  airportPickup('airport_pickup', ['/airport-pickup']),
  events('events', ['/events']),
  marketplace('marketplace', ['/marketplace']),
  advisory('advisory', ['/advisory']),
  localStores('local_stores', ['/local-stores']),
  carRentals('car_rentals', ['/car-rentals']),
  loans('loans', ['/loans']),
  blog('blog', ['/blog']),
  referrals('referrals', ['/referrals']);

  const PlatformModule(this.key, this.paths);
  final String key;
  final List<String> paths;

  static PlatformModule? forPath(String path) {
    for (final m in values) {
      if (m.paths.any((p) => path == p || path.startsWith('$p/'))) return m;
    }
    return null;
  }
}

/// Hidden in the website's code regardless of the admin switch ("Hide the job
/// portal for now": nav entries removed and /jobs redirected to the home page).
const Set<PlatformModule> kHiddenModules = {PlatformModule.jobs};

/// `GET /v1/settings/public`: module switches, maintenance mode, contact and the photo limit.
class PublicSettings extends Equatable {
  const PublicSettings({
    this.disabled = const {},
    this.maintenanceEnabled = false,
    this.maintenanceMessage = '',
    this.supportEmail = 'info@settledhub.com',
    this.maxImages = 10,
  });

  /// Before the first response arrives everything the backend defaults to stays on.
  static const defaults = PublicSettings();

  factory PublicSettings.fromJson(Map<String, dynamic> json) {
    final modules = J.map(json['modules']);
    final maintenance = J.map(json['maintenance']);
    final contact = J.map(json['contact']);
    return PublicSettings(
      disabled: {
        for (final m in PlatformModule.values)
          if (modules.containsKey(m.key) && !J.boolean(modules[m.key], true)) m,
      },
      maintenanceEnabled: J.boolean(maintenance['enabled']),
      maintenanceMessage: J.str(maintenance['message']).trim(),
      supportEmail: J.str(contact['supportEmail'], 'info@settledhub.com'),
      maxImages: J.integer(J.map(json['listingRules'])['maxImages'], 10).clamp(1, 30),
    );
  }

  /// Modules an admin switched off in Settings.
  final Set<PlatformModule> disabled;
  final bool maintenanceEnabled;
  final String maintenanceMessage;
  final String supportEmail;
  final int maxImages;

  bool isEnabled(PlatformModule m) => !disabled.contains(m) && !kHiddenModules.contains(m);

  bool isPathEnabled(String path) {
    final m = PlatformModule.forPath(path);
    return m == null || isEnabled(m);
  }

  @override
  List<Object?> get props => [disabled, maintenanceEnabled, maintenanceMessage, supportEmail, maxImages];
}
