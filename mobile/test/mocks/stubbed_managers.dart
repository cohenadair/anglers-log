import 'package:material_ui/material_ui.dart';
import 'package:mobile/angler_manager.dart';
import 'package:mobile/app_manager.dart';
import 'package:mobile/backup_restore_manager.dart';
import 'package:mobile/bait_category_manager.dart';
import 'package:mobile/bait_manager.dart';
import 'package:mobile/body_of_water_manager.dart';
import 'package:mobile/catch_manager.dart';
import 'package:mobile/custom_entity_manager.dart';
import 'package:mobile/fishing_license_manager.dart';
import 'package:mobile/fishing_spot_manager.dart';
import 'package:mobile/gear_manager.dart';
import 'package:mobile/gps_trail_manager.dart';
import 'package:mobile/image_manager.dart';
import 'package:mobile/l10n/gen/localizations.dart';
import 'package:mobile/l10n/syncfusion/sf_localizations.dart';
import 'package:mobile/local_database_manager.dart';
import 'package:mobile/location_monitor.dart';
import 'package:mobile/method_manager.dart';
import 'package:mobile/notification_manager.dart';
import 'package:mobile/poll_manager.dart';
import 'package:mobile/properties_manager.dart';
import 'package:mobile/report_manager.dart';
import 'package:mobile/species_manager.dart';
import 'package:mobile/trip_manager.dart';
import 'package:mobile/user_preference_manager.dart';
import 'package:mobile/water_clarity_manager.dart';
import 'package:mobile/wrappers/csv_wrapper.dart';
import 'package:mobile/wrappers/drive_api_wrapper.dart';
import 'package:mobile/wrappers/exif_wrapper.dart';
import 'package:mobile/wrappers/geolocator_wrapper.dart';
import 'package:mobile/wrappers/google_sign_in_wrapper.dart';
import 'package:mobile/wrappers/image_compress_wrapper.dart';
import 'package:mobile/wrappers/image_picker_wrapper.dart';
import 'package:mobile/wrappers/isolates_wrapper.dart';
import 'package:mobile/wrappers/mapbox_wrapper.dart';
import 'package:mobile/wrappers/photo_manager_wrapper.dart';
import 'package:mobile/wrappers/services_wrapper.dart';
import 'package:mockito/mockito.dart';

import '../../../../adair-flutter-lib/test/test_utils/stubbed_managers.dart'
    as s;
import '../../../../adair-flutter-lib/test/test_utils/testable.dart';
import '../test_utils.dart';
import 'mocks.dart';
import 'mocks.mocks.dart';

class StubbedManagers {
  late final s.StubbedManagers lib;

  MockAppManager app = MockAppManager();

  MockAnglerManager anglerManager = MockAnglerManager();
  MockBackupRestoreManager backupRestoreManager = MockBackupRestoreManager();
  MockBaitCategoryManager baitCategoryManager = MockBaitCategoryManager();
  MockBaitManager baitManager = MockBaitManager();
  MockBodyOfWaterManager bodyOfWaterManager = MockBodyOfWaterManager();
  MockCatchManager catchManager = MockCatchManager();
  MockCustomEntityManager customEntityManager = MockCustomEntityManager();
  MockFishingLicenseManager fishingLicenseManager = MockFishingLicenseManager();
  MockFishingSpotManager fishingSpotManager = MockFishingSpotManager();
  MockGearManager gearManager = MockGearManager();
  MockGpsTrailManager gpsTrailManager = MockGpsTrailManager();
  MockImageManager imageManager = MockImageManager();
  MockLocalDatabaseManager localDatabaseManager = MockLocalDatabaseManager();
  MockLocationMonitor locationMonitor = MockLocationMonitor();
  MockMethodManager methodManager = MockMethodManager();
  MockNotificationManager notificationManager = MockNotificationManager();
  MockPollManager pollManager = MockPollManager();
  MockPropertiesManager propertiesManager = MockPropertiesManager();
  MockRegionManager regionManager = MockRegionManager();
  MockReportManager reportManager = MockReportManager();
  MockSpeciesManager speciesManager = MockSpeciesManager();
  MockTripManager tripManager = MockTripManager();
  MockUserPreferenceManager userPreferenceManager = MockUserPreferenceManager();
  MockWaterClarityManager waterClarityManager = MockWaterClarityManager();

  MockCsvWrapper csvWrapper = MockCsvWrapper();
  MockDriveApiWrapper driveApiWrapper = MockDriveApiWrapper();
  MockExifWrapper exifWrapper = MockExifWrapper();
  MockGeolocatorWrapper geolocatorWrapper = MockGeolocatorWrapper();
  MockGoogleSignInWrapper googleSignInWrapper = MockGoogleSignInWrapper();
  MockImageCompressWrapper imageCompressWrapper = MockImageCompressWrapper();
  MockImagePickerWrapper imagePickerWrapper = MockImagePickerWrapper();
  MockIsolatesWrapper isolatesWrapper = MockIsolatesWrapper();
  MockMapboxWrapper mapboxWrapper = MockMapboxWrapper();
  MockPhotoManagerWrapper photoManagerWrapper = MockPhotoManagerWrapper();
  MockRegionSettingsWrapper regionSettingsWrapper = MockRegionSettingsWrapper();
  MockServicesWrapper servicesWrapper = MockServicesWrapper();

  static StubbedManagers create() =>
      StubbedManagers._(s.StubbedManagers.create());

  StubbedManagers._(this.lib) {
    AnglerManager.set(anglerManager);
    BackupRestoreManager.set(backupRestoreManager);
    BaitCategoryManager.set(baitCategoryManager);
    BaitManager.set(baitManager);
    BodyOfWaterManager.set(bodyOfWaterManager);
    CustomEntityManager.set(customEntityManager);
    GearManager.set(gearManager);
    GpsTrailManager.set(gpsTrailManager);
    ImageManager.set(imageManager);
    LocationMonitor.set(locationMonitor);
    MethodManager.set(methodManager);
    NotificationManager.set(notificationManager);
    ReportManager.set(reportManager);
    SpeciesManager.set(speciesManager);
    TripManager.set(tripManager);
    WaterClarityManager.set(waterClarityManager);
    CsvWrapper.set(csvWrapper);
    DriveApiWrapper.set(driveApiWrapper);
    ExifWrapper.set(exifWrapper);
    GeolocatorWrapper.set(geolocatorWrapper);
    GoogleSignInWrapper.set(googleSignInWrapper);
    ImageCompressWrapper.set(imageCompressWrapper);
    ImagePickerWrapper.set(imagePickerWrapper);
    IsolatesWrapper.set(isolatesWrapper);
    PhotoManagerWrapper.set(photoManagerWrapper);
    ServicesWrapper.set(servicesWrapper);

    AppManager.set(app);
    CatchManager.set(catchManager);
    FishingLicenseManager.set(fishingLicenseManager);
    FishingSpotManager.set(fishingSpotManager);
    when(localDatabaseManager.databasePath()).thenReturn("");
    LocalDatabaseManager.set(localDatabaseManager);
    MapboxWrapper.set(mapboxWrapper);
    PollManager.set(pollManager);
    PropertiesManager.set(propertiesManager);
    when(userPreferenceManager.userName).thenReturn(null);
    when(userPreferenceManager.userEmail).thenReturn(null);
    UserPreferenceManager.set(userPreferenceManager);
    stubRegionManager(regionManager);

    // Setup default listener stubs on EntityListener classes, since
    // addTypedListener is called often in tests, but rarely actually used.
    when(
      anglerManager.addTypedListener(
        onAdd: anyNamed("onAdd"),
        onUpdate: anyNamed("onUpdate"),
        onDelete: anyNamed("onDelete"),
        onReset: anyNamed("onReset"),
      ),
    ).thenReturn(MockStreamSubscription());

    when(anglerManager.entity(any)).thenReturn(null);

    when(
      baitCategoryManager.addTypedListener(
        onAdd: anyNamed("onAdd"),
        onUpdate: anyNamed("onUpdate"),
        onDelete: anyNamed("onDelete"),
        onReset: anyNamed("onReset"),
      ),
    ).thenReturn(MockStreamSubscription());
    when(baitCategoryManager.entity(any)).thenReturn(null);

    when(
      baitManager.addTypedListener(
        onAdd: anyNamed("onAdd"),
        onUpdate: anyNamed("onUpdate"),
        onDelete: anyNamed("onDelete"),
        onReset: anyNamed("onReset"),
      ),
    ).thenReturn(MockStreamSubscription());
    when(baitManager.entity(any)).thenReturn(null);
    when(baitManager.list(any)).thenReturn([]);

    when(
      bodyOfWaterManager.addTypedListener(
        onAdd: anyNamed("onAdd"),
        onUpdate: anyNamed("onUpdate"),
        onDelete: anyNamed("onDelete"),
        onReset: anyNamed("onReset"),
      ),
    ).thenReturn(MockStreamSubscription());
    when(bodyOfWaterManager.entity(any)).thenReturn(null);
    when(bodyOfWaterManager.list(any)).thenReturn([]);

    when(
      catchManager.addTypedListener(
        onAdd: anyNamed("onAdd"),
        onUpdate: anyNamed("onUpdate"),
        onDelete: anyNamed("onDelete"),
        onReset: anyNamed("onReset"),
      ),
    ).thenReturn(MockStreamSubscription());
    when(catchManager.entity(any)).thenReturn(null);

    when(
      customEntityManager.addTypedListener(
        onAdd: anyNamed("onAdd"),
        onUpdate: anyNamed("onUpdate"),
        onDelete: anyNamed("onDelete"),
        onReset: anyNamed("onReset"),
      ),
    ).thenReturn(MockStreamSubscription());
    when(customEntityManager.entity(any)).thenReturn(null);

    when(
      fishingLicenseManager.addTypedListener(
        onAdd: anyNamed("onAdd"),
        onUpdate: anyNamed("onUpdate"),
        onDelete: anyNamed("onDelete"),
        onReset: anyNamed("onReset"),
      ),
    ).thenReturn(MockStreamSubscription());
    when(fishingLicenseManager.entity(any)).thenReturn(null);

    when(
      fishingSpotManager.addTypedListener(
        onAdd: anyNamed("onAdd"),
        onUpdate: anyNamed("onUpdate"),
        onDelete: anyNamed("onDelete"),
        onReset: anyNamed("onReset"),
      ),
    ).thenReturn(MockStreamSubscription());
    when(fishingSpotManager.entity(any)).thenReturn(null);

    when(
      gearManager.addTypedListener(
        onAdd: anyNamed("onAdd"),
        onUpdate: anyNamed("onUpdate"),
        onDelete: anyNamed("onDelete"),
        onReset: anyNamed("onReset"),
      ),
    ).thenReturn(MockStreamSubscription());
    when(gearManager.entity(any)).thenReturn(null);

    when(
      gpsTrailManager.addTypedListener(
        onAdd: anyNamed("onAdd"),
        onUpdate: anyNamed("onUpdate"),
        onDelete: anyNamed("onDelete"),
        onReset: anyNamed("onReset"),
      ),
    ).thenReturn(MockStreamSubscription());
    when(gpsTrailManager.entity(any)).thenReturn(null);

    when(
      methodManager.addTypedListener(
        onAdd: anyNamed("onAdd"),
        onUpdate: anyNamed("onUpdate"),
        onDelete: anyNamed("onDelete"),
        onReset: anyNamed("onReset"),
      ),
    ).thenReturn(MockStreamSubscription());
    when(methodManager.entity(any)).thenReturn(null);

    when(
      reportManager.addTypedListener(
        onAdd: anyNamed("onAdd"),
        onUpdate: anyNamed("onUpdate"),
        onDelete: anyNamed("onDelete"),
        onReset: anyNamed("onReset"),
      ),
    ).thenReturn(MockStreamSubscription());
    when(reportManager.entity(any)).thenReturn(null);

    when(
      speciesManager.addTypedListener(
        onAdd: anyNamed("onAdd"),
        onUpdate: anyNamed("onUpdate"),
        onDelete: anyNamed("onDelete"),
        onReset: anyNamed("onReset"),
      ),
    ).thenReturn(MockStreamSubscription());
    when(speciesManager.entity(any)).thenReturn(null);

    when(
      tripManager.addTypedListener(
        onAdd: anyNamed("onAdd"),
        onUpdate: anyNamed("onUpdate"),
        onDelete: anyNamed("onDelete"),
        onReset: anyNamed("onReset"),
      ),
    ).thenReturn(MockStreamSubscription());

    when(userPreferenceManager.themeMode).thenReturn(ThemeMode.light);

    when(
      waterClarityManager.addTypedListener(
        onAdd: anyNamed("onAdd"),
        onUpdate: anyNamed("onUpdate"),
        onDelete: anyNamed("onDelete"),
        onReset: anyNamed("onReset"),
      ),
    ).thenReturn(MockStreamSubscription());
    when(waterClarityManager.entity(any)).thenReturn(null);

    Testable.additionalLocalizations = [
      const SfLocalizationsOverrideDelegate(),
      AnglersLogLocalizations.delegate,
    ];
    Testable.additionalLocales = AnglersLogLocalizations.supportedLocales;
  }
}
