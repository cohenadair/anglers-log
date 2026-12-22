import 'dart:async';

import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/managers/notification_manager_base.dart';
import 'package:adair_flutter_lib/utils/log.dart';
import 'package:adair_flutter_lib/wrappers/permission_handler_wrapper.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/user_preference_manager.dart';

import 'backup_restore_manager.dart';

class NotificationManager extends NotificationManagerBase {
  static var _instance = NotificationManager._();

  static NotificationManager get get => _instance;

  @visibleForTesting
  static void set(NotificationManager manager) => _instance = manager;

  @visibleForTesting
  static void reset() => _instance = NotificationManager._();

  NotificationManager._();

  static const _idBackup = 1;
  static const _androidChannelIdBackup = "channel-id-backup";

  final _log = const Log("NotificationManager");

  BackupRestoreManager get _backupRestoreManager => BackupRestoreManager.get;

  @override
  Future<void> init() async {
    await super.init();
    _backupRestoreManager.progressStream.listen(_onBackupRestoreProgressEvent);
  }

  Future<void> _onBackupRestoreProgressEvent(
    BackupRestoreProgress progress,
  ) async {
    if (!progress.isError) {
      return;
    }

    // Only notify of an error if auto-backup is enabled.
    if (!UserPreferenceManager.get.autoBackup) {
      return;
    }

    // iOS throws (UNErrorDomain 2003) when showing a notification the user
    // hasn't authorized. The backup error is still surfaced in-app via
    // BackupRestoreManager.hasLastProgressError, so skipping is safe.
    if (!(await PermissionHandlerWrapper.get.isNotificationGranted)) {
      _log.d("Notification permission not granted; skipping notification");
      return;
    }

    try {
      await show(
        id: _idBackup,
        title: L10n.get.app.notificationErrorBackupTitle,
        body: L10n.get.app.notificationErrorBackupBody,
        details: NotificationDetails(
          android: AndroidNotificationDetails(
            _androidChannelIdBackup,
            L10n.get.app.notificationChannelNameBackup,
            importance: Importance.max,
            priority: Priority.high,
          ),
          // Note that the default values for iOS are sufficient for now.
        ),
      );
    } catch (e) {
      _log.e(e, reason: "Showing backup error notification");
    }
  }

  Future<bool> requestPermission(BuildContext context) {
    return super.requestPermissionIfNeeded(
      context: context,
      userDescription: L10n.get.app.notificationPermissionPageDesc,
    );
  }
}
