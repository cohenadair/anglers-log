import 'package:mobile/app_manager.dart';
import 'package:mobile/local_database_manager.dart';
import 'package:mobile/poll_manager.dart';
import 'package:mobile/user_preference_manager.dart';
import 'package:mockito/mockito.dart';
import 'package:test/test.dart';

import 'mocks/mocks.mocks.dart';
import 'mocks/stubbed_managers.dart';
import 'test_utils.dart';

void main() {
  late StubbedManagers managers;
  late MockPollManager pollManager;

  setUp(() {
    managers = StubbedManagers.create();
    when(managers.mapboxWrapper.setAccessToken(any)).thenAnswer((_) {});
    when(managers.propertiesManager.mapboxApiKey).thenReturn("test-api-key");

    AppManager.reset();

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
      managers.locationMonitor.initialize(),
    ).thenAnswer((_) => Future.value());
    when(managers.anglerManager.init()).thenAnswer((_) => Future.value());
    when(managers.baitCategoryManager.init()).thenAnswer((_) => Future.value());
    when(managers.baitManager.init()).thenAnswer((_) => Future.value());
    when(managers.bodyOfWaterManager.init()).thenAnswer((_) => Future.value());
    when(managers.customEntityManager.init()).thenAnswer((_) => Future.value());
    when(managers.fishingSpotManager.init()).thenAnswer((_) => Future.value());
    when(managers.gpsTrailManager.init()).thenAnswer((_) => Future.value());
    when(managers.methodManager.init()).thenAnswer((_) => Future.value());
    when(managers.reportManager.init()).thenAnswer((_) => Future.value());
    when(managers.speciesManager.init()).thenAnswer((_) => Future.value());
    when(managers.tripManager.init()).thenAnswer((_) => Future.value());
    when(managers.waterClarityManager.init()).thenAnswer((_) => Future.value());
    when(
      managers.backupRestoreManager.initialize(),
    ).thenAnswer((_) => Future.value());
    when(managers.imageManager.initialize()).thenAnswer((_) => Future.value());
    when(managers.notificationManager.init()).thenAnswer((_) => Future.value());

    stubRegionManager(MockRegionManager());
  });

  test("Initialize on startup", () async {
    await AppManager.get.init(isStartup: true);
    verify(managers.locationMonitor.initialize()).called(1);
    verify(managers.backupRestoreManager.initialize()).called(1);
    verify(managers.imageManager.initialize()).called(1);
    verify(managers.notificationManager.init()).called(1);
    verify(pollManager.initialize()).called(1);
  });

  test("Contact info saved by the app is carried over", () async {
    await AppManager.get.init(isStartup: true);
    verify(
      managers.lib.contactInfoManager.migrate(name: "Name", email: "a@b.com"),
    ).called(1);
  });

  test("Initialize after startup", () async {
    await AppManager.get.init(isStartup: false);
    verifyNever(managers.locationMonitor.initialize());
    verifyNever(managers.backupRestoreManager.initialize());
    verifyNever(managers.imageManager.initialize());
    verifyNever(managers.notificationManager.init());
    verifyNever(pollManager.initialize());
  });
}
