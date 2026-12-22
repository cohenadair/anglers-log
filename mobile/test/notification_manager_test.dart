import 'dart:async';

import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/pages/notification_permission_page.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/backup_restore_manager.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/notification_manager.dart';
import 'package:mockito/mockito.dart';

import '../../../adair-flutter-lib/test/mocks/mocks.mocks.dart';
import '../../../adair-flutter-lib/test/test_utils/testable.dart';
import 'mocks/mocks.mocks.dart';
import 'mocks/stubbed_managers.dart';

void main() {
  late StubbedManagers managers;
  late NotificationManager notificationManager;
  late MockFlutterLocalNotificationsPlugin notificationsPlugin;

  late StreamController<BackupRestoreProgress> progressController;

  setUp(() {
    managers = StubbedManagers.create();
    NotificationManager.reset();
    notificationManager = NotificationManager.get;

    progressController = StreamController<BackupRestoreProgress>.broadcast();
    when(
      managers.backupRestoreManager.progressStream,
    ).thenAnswer((_) => progressController.stream);

    notificationsPlugin = MockFlutterLocalNotificationsPlugin();
    when(
      notificationsPlugin.initialize(
        any,
        onDidReceiveNotificationResponse: anyNamed(
          "onDidReceiveNotificationResponse",
        ),
      ),
    ).thenAnswer((_) => Future.value());
    when(
      managers.lib.localNotificationsWrapper.newInstance(),
    ).thenReturn(notificationsPlugin);
  });

  test("Listens to backup progress stream", () async {
    await notificationManager.init();
    expect(progressController.hasListener, isTrue);
  });

  test("Notification not shown if auto-backup is not enabled", () async {
    when(managers.userPreferenceManager.autoBackup).thenReturn(false);
    await notificationManager.init();

    progressController.add(
      BackupRestoreProgress(BackupRestoreProgressEnum.signedOut),
    );
    await pumpEventQueue();

    verify(managers.userPreferenceManager.autoBackup).called(1);
    verifyNever(managers.lib.permissionHandlerWrapper.isNotificationGranted);
    verifyNever(notificationsPlugin.show(any, any, any, any));
  });

  test("Notification not shown if backup event is not an error", () async {
    await notificationManager.init();

    var progress = MockBackupRestoreProgress();
    when(progress.isError).thenReturn(false);

    progressController.add(progress);
    await untilCalled(progress.isError);

    verifyNever(managers.userPreferenceManager.autoBackup);
  });

  test("Notification not shown without permission", () async {
    when(managers.userPreferenceManager.autoBackup).thenReturn(true);
    when(
      managers.lib.permissionHandlerWrapper.isNotificationGranted,
    ).thenAnswer((_) => Future.value(false));
    await notificationManager.init();

    progressController.add(
      BackupRestoreProgress(BackupRestoreProgressEnum.signedOut),
    );
    await pumpEventQueue();

    verify(
      managers.lib.permissionHandlerWrapper.isNotificationGranted,
    ).called(1);
    verifyNever(notificationsPlugin.show(any, any, any, any));
  });

  testWidgets("Notification shown on backup errors", (tester) async {
    await buildContext(tester);
    when(managers.userPreferenceManager.autoBackup).thenReturn(true);
    when(
      managers.lib.permissionHandlerWrapper.isNotificationGranted,
    ).thenAnswer((_) => Future.value(true));
    when(
      notificationsPlugin.show(any, any, any, any),
    ).thenAnswer((_) => Future.value());
    await notificationManager.init();

    progressController.add(
      BackupRestoreProgress(BackupRestoreProgressEnum.signedOut),
    );
    await tester.pump();

    var result = verify(
      notificationsPlugin.show(any, captureAny, captureAny, any),
    );
    result.called(1);
    expect(result.captured, [
      L10n.get.app.notificationErrorBackupTitle,
      L10n.get.app.notificationErrorBackupBody,
    ]);
  });

  testWidgets("Notification show error is caught", (tester) async {
    await buildContext(tester);
    when(managers.userPreferenceManager.autoBackup).thenReturn(true);
    when(
      managers.lib.permissionHandlerWrapper.isNotificationGranted,
    ).thenAnswer((_) => Future.value(true));
    when(notificationsPlugin.show(any, any, any, any)).thenAnswer(
      (_) => Future.error(
        PlatformException(
          code: "Error 2003",
          message:
              "Repository could not save notification. Source is not "
              "authorized.",
        ),
      ),
    );
    await notificationManager.init();

    progressController.add(
      BackupRestoreProgress(BackupRestoreProgressEnum.signedOut),
    );
    await tester.pump();

    // An uncaught error from the stream listener would fail this test.
    verify(notificationsPlugin.show(any, any, any, any)).called(1);
    expect(tester.takeException(), isNull);
  });

  testWidgets("requestPermission explains the request", (tester) async {
    when(
      managers.lib.permissionHandlerWrapper.isNotificationDenied,
    ).thenAnswer((_) => Future.value(true));

    unawaited(
      notificationManager.requestPermission(await buildContext(tester)),
    );
    await tester.pumpAndSettle();

    expect(find.byType(NotificationPermissionPage), findsOneWidget);
  });
}
