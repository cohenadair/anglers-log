import 'package:adair_flutter_lib/adair_flutter_lib.dart';
import 'package:adair_flutter_lib/managers/app_review_manager.dart';
import 'package:adair_flutter_lib/managers/contact_info_manager.dart';
import 'package:adair_install_attribution/install_attribution_manager.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/gps_trail_manager.dart';
import 'package:mobile/poll_manager.dart';
import 'package:mobile/properties_manager.dart';
import 'package:mobile/region_manager.dart';
import 'package:mobile/wrappers/mapbox_wrapper.dart';

import 'angler_manager.dart';
import 'backup_restore_manager.dart';
import 'bait_category_manager.dart';
import 'bait_manager.dart';
import 'body_of_water_manager.dart';
import 'catch_manager.dart';
import 'custom_entity_manager.dart';
import 'fishing_license_manager.dart';
import 'fishing_spot_manager.dart';
import 'gear_manager.dart';
import 'image_manager.dart';
import 'local_database_manager.dart';
import 'location_monitor.dart';
import 'method_manager.dart';
import 'notification_manager.dart';
import 'report_manager.dart';
import 'species_manager.dart';
import 'trip_manager.dart';
import 'user_preference_manager.dart';
import 'water_clarity_manager.dart';

class AppManager {
  static var _instance = AppManager._();

  static AppManager get get => _instance;

  @visibleForTesting
  static void set(AppManager manager) => _instance = manager;

  @visibleForTesting
  static void reset() => _instance = AppManager._();

  AppManager._();

  /// Initializes this [AppManager] instance. If [isStartup] is true, all
  /// managers and monitors are initialized; otherwise, only database dependent
  /// managers and monitors are initialized.
  Future<void> init({bool isStartup = true}) async {
    await AdairFlutterLib.get.init();

    // Firebase.
    MapboxWrapper.get.setAccessToken(PropertiesManager.get.mapboxApiKey);

    // Managers that don't need to refresh after startup.
    if (isStartup) {
      await InstallAttributionManager.get.init();
      await RegionManager.get.init();
      await LocationMonitor.get.initialize();
      await PollManager.get.initialize();
    }

    // Need to initialize the local database before anything else, since all
    // entity managers depend on the local database.
    await LocalDatabaseManager.get.init();
    await UserPreferenceManager.get.init();
    await ContactInfoManager.get.init();
    await ContactInfoManager.get.migrate(
      name: UserPreferenceManager.get.userName,
      email: UserPreferenceManager.get.userEmail,
    );
    await AppReviewManager.get.init();
    await AnglerManager.get.init();
    await BaitCategoryManager.get.init();
    await BaitManager.get.init();
    await BodyOfWaterManager.get.init();
    await CatchManager.get.init();
    await CustomEntityManager.get.init();
    await FishingLicenseManager.get.init();
    await FishingSpotManager.get.init();
    await GearManager.get.init();
    await GpsTrailManager.get.init();
    await MethodManager.get.init();
    await ReportManager.get.init();
    await SpeciesManager.get.init();
    await TripManager.get.init();
    await WaterClarityManager.get.init();

    // Managers that depend on other managers.
    if (isStartup) {
      // Must be done before BackupRestoreManager so subscriptions are fired on
      // startup if needed.
      await NotificationManager.get.init();

      await BackupRestoreManager.get.initialize();
      await ImageManager.get.initialize();
    }
  }
}
