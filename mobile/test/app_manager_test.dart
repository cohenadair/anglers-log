import 'package:mobile/app_manager.dart';
import 'package:mobile/local_database_manager.dart';
import 'package:mobile/poll_manager.dart';
import 'package:mobile/user_preference_manager.dart';
import 'package:mockito/mockito.dart';
import 'package:test/test.dart';

import 'mocks/mocks.mocks.dart';
import 'mocks/stubbed_managers.dart';
import 'test_utils.dart';

class TestAppManager extends AppManager {
  @override
  MockAnglerManager anglerManager = MockAnglerManager();

  @override
  MockBaitCategoryManager baitCategoryManager = MockBaitCategoryManager();

  @override
  MockBaitManager baitManager = MockBaitManager();

  @override
  MockBodyOfWaterManager bodyOfWaterManager = MockBodyOfWaterManager();

  @override
  MockCustomEntityManager customEntityManager = MockCustomEntityManager();

  @override
  MockGearManager gearManager = MockGearManager();

  @override
  MockGpsTrailManager gpsTrailManager = MockGpsTrailManager();

  @override
  MockMethodManager methodManager = MockMethodManager();

  @override
  MockReportManager reportManager = MockReportManager();

  @override
  MockSpeciesManager speciesManager = MockSpeciesManager();

  @override
  MockTripManager tripManager = MockTripManager();

  @override
  MockWaterClarityManager waterClarityManager = MockWaterClarityManager();

  @override
  MockLocationMonitor locationMonitor = MockLocationMonitor();

  @override
  MockBackupRestoreManager backupRestoreManager = MockBackupRestoreManager();

  @override
  MockImageManager imageManager = MockImageManager();

  @override
  MockNotificationManager notificationManager = MockNotificationManager();
}

void main() {
  late StubbedManagers managers;
  late TestAppManager appManager;
  late MockPollManager pollManager;

  setUp(() async {
    managers = await StubbedManagers.create();
    when(managers.mapboxWrapper.setAccessToken(any)).thenAnswer((_) {});
    when(managers.propertiesManager.mapboxApiKey).thenReturn("test-api-key");

    appManager = TestAppManager();

    var localDatabaseManager = MockLocalDatabaseManager();
    when(localDatabaseManager.init()).thenAnswer((_) => Future.value());
    LocalDatabaseManager.set(localDatabaseManager);

    var userPreferenceManager = MockUserPreferenceManager();
    when(userPreferenceManager.init()).thenAnswer((_) => Future.value());
    when(userPreferenceManager.userName).thenReturn("Name");
    when(userPreferenceManager.userEmail).thenReturn("a@b.com");
    UserPreferenceManager.set(userPreferenceManager);

    pollManager = MockPollManager();
    when(pollManager.initialize()).thenAnswer((_) => Future.value());
    PollManager.set(pollManager);

    when(
      appManager.locationMonitor.initialize(),
    ).thenAnswer((_) => Future.value());
    when(appManager.anglerManager.init()).thenAnswer((_) => Future.value());
    when(
      appManager.baitCategoryManager.init(),
    ).thenAnswer((_) => Future.value());
    when(appManager.baitManager.init()).thenAnswer((_) => Future.value());
    when(
      appManager.bodyOfWaterManager.init(),
    ).thenAnswer((_) => Future.value());
    when(
      appManager.customEntityManager.init(),
    ).thenAnswer((_) => Future.value());
    when(managers.fishingSpotManager.init()).thenAnswer((_) => Future.value());
    when(appManager.gpsTrailManager.init()).thenAnswer((_) => Future.value());
    when(appManager.methodManager.init()).thenAnswer((_) => Future.value());
    when(appManager.reportManager.init()).thenAnswer((_) => Future.value());
    when(appManager.speciesManager.init()).thenAnswer((_) => Future.value());
    when(appManager.tripManager.init()).thenAnswer((_) => Future.value());
    when(
      appManager.waterClarityManager.init(),
    ).thenAnswer((_) => Future.value());
    when(
      appManager.backupRestoreManager.initialize(),
    ).thenAnswer((_) => Future.value());
    when(
      appManager.imageManager.initialize(),
    ).thenAnswer((_) => Future.value());
    when(
      appManager.notificationManager.init(),
    ).thenAnswer((_) => Future.value());

    stubRegionManager(MockRegionManager());
  });

  test("Initialize on startup", () async {
    await appManager.init(isStartup: true);
    verify(appManager.locationMonitor.initialize()).called(1);
    verify(appManager.backupRestoreManager.initialize()).called(1);
    verify(appManager.imageManager.initialize()).called(1);
    verify(appManager.notificationManager.init()).called(1);
    verify(pollManager.initialize()).called(1);
  });

  test("Contact info saved by the app is carried over", () async {
    await appManager.init(isStartup: true);
    verify(
      managers.lib.contactInfoManager.migrate(name: "Name", email: "a@b.com"),
    ).called(1);
  });

  test("Initialize after startup", () async {
    await appManager.init(isStartup: false);
    verifyNever(appManager.locationMonitor.initialize());
    verifyNever(appManager.backupRestoreManager.initialize());
    verifyNever(appManager.imageManager.initialize());
    verifyNever(appManager.notificationManager.init());
    verifyNever(pollManager.initialize());
  });
}
