import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart';
import 'package:googleapis_auth/googleapis_auth.dart';
import 'package:mobile/backup_restore_manager.dart';
import 'package:mobile/catch_manager.dart';
import 'package:mobile/model/gen/anglers_log.pb.dart';
import 'package:mobile/user_preference_manager.dart';
import 'package:mobile/utils/protobuf_utils.dart';
import 'package:mockito/mockito.dart';
import 'package:quiver/testing/async.dart';
import 'package:test/test.dart';

import '../../../adair-flutter-lib/test/test_utils/async.dart';
import 'mocks/mocks.dart';
import 'mocks/mocks.mocks.dart';
import 'mocks/stubbed_managers.dart';
import 'test_utils.dart';

void main() {
  late StubbedManagers managers;
  late MockGoogleSignInAccount account;
  late MockGoogleSignInAuthorizationClient authorizationClient;
  late MockDriveApi driveApi;
  late MockHttpClient httpClient;

  late BackupRestoreManager backupRestoreManager;

  var imgExt = ".jpg"; // From BackupRestoreManager.
  var databaseName = "anglerslog.db"; // From BackupRestoreManager.
  var databasePath = "path/to/db/$databaseName";

  setUp(() {
    managers = StubbedManagers.create();

    when(
      managers.catchManager.listen(any),
    ).thenAnswer((_) => MockStreamSubscription());
    when(
      managers.tripManager.listen(any),
    ).thenAnswer((_) => MockStreamSubscription());
    when(
      managers.baitManager.listen(any),
    ).thenAnswer((_) => MockStreamSubscription());
    when(
      managers.fishingSpotManager.listen(any),
    ).thenAnswer((_) => MockStreamSubscription());

    httpClient = MockHttpClient();
    when(managers.lib.httpWrapper.newClient()).thenReturn(httpClient);

    driveApi = MockDriveApi();
    when(managers.driveApiWrapper.newInstance(any)).thenReturn(driveApi);

    when(
      managers.imageManager.save(any, compress: anyNamed("compress")),
    ).thenAnswer((_) => Future.value([]));

    when(
      managers.localDatabaseManager.insertOrReplace(any, any),
    ).thenAnswer((_) => Future.value(true));
    when(
      managers.localDatabaseManager.delete(
        any,
        where: anyNamed("where"),
        whereArgs: anyNamed("whereArgs"),
      ),
    ).thenAnswer((_) => Future.value(true));
    when(
      managers.localDatabaseManager.replaceDatabase(any),
    ).thenAnswer((_) => Future.value());

    when(
      managers.propertiesManager.googleSignInServerClientId,
    ).thenReturn("test-server-client-id");

    when(managers.userPreferenceManager.didSetupBackup).thenReturn(true);
    when(
      managers.userPreferenceManager.stream,
    ).thenAnswer((_) => const Stream.empty());
    when(managers.userPreferenceManager.autoAddCatchesToTrip).thenReturn(false);

    account = MockGoogleSignInAccount();
    when(account.email).thenReturn("test@test.com");
    authorizationClient = MockGoogleSignInAuthorizationClient();
    when(account.authorizationClient).thenReturn(authorizationClient);
    when(authorizationClient.authorizationForScopes(any)).thenAnswer(
      (_) => Future.value(
        const GoogleSignInClientAuthorization(accessToken: "token"),
      ),
    );

    when(
      managers.googleSignInWrapper.initialize(
        serverClientId: anyNamed("serverClientId"),
      ),
    ).thenAnswer((_) => Future.value());
    when(
      managers.googleSignInWrapper.attemptLightweightAuthentication(),
    ).thenAnswer((_) => Future.value(account));
    when(
      managers.googleSignInWrapper.disconnect(),
    ).thenAnswer((_) => Future.value());
    when(
      managers.googleSignInWrapper.signOut(),
    ).thenAnswer((_) => Future.value());
    when(
      authorizationClient.clearAuthorizationToken(
        accessToken: anyNamed("accessToken"),
      ),
    ).thenAnswer((_) => Future.value());

    BackupRestoreManager.reset();
    backupRestoreManager = BackupRestoreManager.get;
  });

  /// Verifies events of [BackupRestoreManager.progressStream], in the order of
  /// [values].
  void verifyProgressStream(List<BackupRestoreProgressEnum> values) {
    int calls = 0;
    backupRestoreManager.progressStream.listen(
      expectAsync1((progress) {
        expect(progress.value, values[calls]);
        calls++;
      }, count: values.length),
    );
  }

  MockFilesResource stubSuccessfulBackup({required bool createDatabase}) {
    var allFileNames = [
      "0$imgExt",
      "1$imgExt",
      "2$imgExt",
      "3$imgExt",
      "4$imgExt",
      "5$imgExt",
    ];

    when(
      managers.imageManager.imageFiles,
    ).thenAnswer((_) => Future.value(allFileNames));

    var mockFile = MockFile();
    when(mockFile.openRead()).thenAnswer((_) => const Stream.empty());
    when(mockFile.length()).thenAnswer((_) => Future.value(1));
    when(managers.lib.ioWrapper.file(any)).thenReturn(mockFile);

    when(managers.localDatabaseManager.databasePath()).thenReturn(databasePath);

    when(
      managers.userPreferenceManager.setLastBackupAt(any),
    ).thenAnswer((_) => Future.value());

    var fileList = MockFileList();
    when(fileList.files).thenReturn([
      File(name: "1$imgExt"),
      File(name: "2$imgExt"),
      File(name: "3$imgExt"),
      ...createDatabase ? [] : [File(id: "db-id", name: databaseName)],
    ]);
    when(fileList.nextPageToken).thenReturn(null);

    var filesResource = MockFilesResource();
    when(
      filesResource.list(
        $fields: anyNamed("\$fields"),
        spaces: anyNamed("spaces"),
        pageToken: anyNamed("pageToken"),
        pageSize: anyNamed("pageSize"),
      ),
    ).thenAnswer((_) => Future.value(fileList));
    when(
      filesResource.update(
        any,
        any,
        uploadOptions: anyNamed("uploadOptions"),
        uploadMedia: anyNamed("uploadMedia"),
      ),
    ).thenAnswer((_) => Future.value(File()));
    when(
      filesResource.create(
        any,
        uploadOptions: anyNamed("uploadOptions"),
        uploadMedia: anyNamed("uploadMedia"),
      ),
    ).thenAnswer((_) => Future.value(File()));

    when(driveApi.files).thenReturn(filesResource);

    return filesResource;
  }

  /// If [drainsStream] is true, downloaded data is read, as a real file would.
  MockFile mockFileForDownload({int length = 1, bool drainsStream = false}) {
    var mockIOSink = MockIOSink();
    when(mockIOSink.addStream(any)).thenAnswer(
      (invocation) => drainsStream
          ? (invocation.positionalArguments.first as Stream<List<int>>).drain()
          : Future.value(),
    );
    when(mockIOSink.close()).thenAnswer((_) => Future.value());

    var mockFile = MockFile();
    when(mockFile.openWrite()).thenReturn(mockIOSink);
    when(mockFile.length()).thenAnswer((_) => Future.value(length));
    when(mockFile.delete()).thenAnswer((_) => Future.value(mockFile));
    when(mockFile.exists()).thenAnswer((_) => Future.value(false));

    return mockFile;
  }

  MockFilesResource stubRestore({List<String> localImages = const []}) {
    when(
      managers.imageManager.imageFiles,
    ).thenAnswer((_) => Future.value(localImages.toList()));
    when(
      managers.localDatabaseManager.databasePath(),
    ).thenReturn("path/to/anglerslog.db");
    var mockFile = mockFileForDownload();
    when(managers.lib.ioWrapper.file(any)).thenReturn(mockFile);

    var fileList = MockFileList();
    when(fileList.files).thenReturn([
      File(id: "1", name: "1$imgExt"),
      File(id: "2", name: "2$imgExt"),
      File(id: "3", name: "3$imgExt"),
      File(id: "abc123", name: databaseName),
    ]);
    when(fileList.nextPageToken).thenReturn(null);

    var filesResource = MockFilesResource();
    when(
      filesResource.list(
        $fields: anyNamed("\$fields"),
        spaces: anyNamed("spaces"),
        pageToken: anyNamed("pageToken"),
        pageSize: anyNamed("pageSize"),
      ),
    ).thenAnswer((_) => Future.value(fileList));
    when(
      filesResource.get(any, downloadOptions: anyNamed("downloadOptions")),
    ).thenAnswer((_) => Future.value(Media(const Stream.empty(), 0)));

    when(driveApi.files).thenReturn(filesResource);

    return filesResource;
  }

  /// Stubs a backup of [imageCount] new images whose uploads don't finish
  /// until the returned [Completer]s are completed, one per upload started.
  List<Completer<File>> stubPendingUploads({required int imageCount}) {
    var filesResource = stubSuccessfulBackup(createDatabase: false);
    when(managers.imageManager.imageFiles).thenAnswer(
      (_) =>
          Future.value(List.generate(imageCount, (i) => "images/a$i$imgExt")),
    );

    final uploads = <Completer<File>>[];
    when(
      filesResource.create(
        any,
        uploadOptions: anyNamed("uploadOptions"),
        uploadMedia: anyNamed("uploadMedia"),
      ),
    ).thenAnswer((_) {
      final upload = Completer<File>();
      uploads.add(upload);
      return upload.future;
    });
    return uploads;
  }

  test("BackupRestoreProgress percentage is null", () async {
    expect(
      BackupRestoreProgress(
        BackupRestoreProgressEnum.apiRequestError,
        percentage: null,
      ).percentageString,
      "",
    );
  });

  test("BackupRestoreProgress percentage is not null", () async {
    expect(
      BackupRestoreProgress(
        BackupRestoreProgressEnum.apiRequestError,
        percentage: 50,
      ).percentageString,
      " (50%)",
    );
  });

  test("Preference changes don't sign the user in", () async {
    // Use real UserPreferenceManager to test listener.
    UserPreferenceManager.reset();
    UserPreferenceManager.get.setDidSetupBackup(false);

    await backupRestoreManager.initialize();
    await UserPreferenceManager.get.setDidSetupBackup(true);

    verifyNever(
      managers.googleSignInWrapper.attemptLightweightAuthentication(),
    );
    verifyNever(managers.googleSignInWrapper.authenticate());
  });

  test("signIn sets up backup when sign in succeeds", () async {
    when(managers.userPreferenceManager.didSetupBackup).thenReturn(false);
    await backupRestoreManager.initialize();

    await backupRestoreManager.signIn();

    expect(backupRestoreManager.isSignedIn, isTrue);
    verify(managers.userPreferenceManager.setDidSetupBackup(true)).called(1);
  });

  test("signIn doesn't set up backup when sign in fails", () async {
    when(managers.userPreferenceManager.didSetupBackup).thenReturn(false);
    when(
      managers.googleSignInWrapper.attemptLightweightAuthentication(),
    ).thenAnswer((_) => Future.value(null));
    when(managers.googleSignInWrapper.authenticate()).thenThrow(
      const GoogleSignInException(code: GoogleSignInExceptionCode.canceled),
    );
    await backupRestoreManager.initialize();

    await backupRestoreManager.signIn();

    expect(backupRestoreManager.isSignedIn, isFalse);
    verifyNever(managers.userPreferenceManager.setDidSetupBackup(any));
  });

  test("signIn retries after startup sign in fails", () async {
    when(
      managers.googleSignInWrapper.attemptLightweightAuthentication(),
    ).thenThrow(
      const GoogleSignInException(code: GoogleSignInExceptionCode.interrupted),
    );
    await backupRestoreManager.initialize();
    expect(backupRestoreManager.isSignedIn, isFalse);

    when(
      managers.googleSignInWrapper.attemptLightweightAuthentication(),
    ).thenAnswer((_) => Future.value(account));
    await backupRestoreManager.signIn();

    expect(backupRestoreManager.isSignedIn, isTrue);
  });

  test("User is logged out when preferences changes", () async {
    // Use real UserPreferenceManager to test listener.
    UserPreferenceManager.reset();
    UserPreferenceManager.get.setDidSetupBackup(true);

    await backupRestoreManager.initialize();

    await UserPreferenceManager.get.setDidSetupBackup(false);
    await untilCalled(managers.googleSignInWrapper.disconnect());
    verify(managers.googleSignInWrapper.disconnect()).called(1);
  });

  test("Authentication is skipped when the user hasn't setup backup", () async {
    when(managers.userPreferenceManager.didSetupBackup).thenReturn(false);
    await backupRestoreManager.initialize();
    verifyNever(
      managers.googleSignInWrapper.attemptLightweightAuthentication(),
    );
  });

  test("Authentication is setup when app starts", () async {
    when(managers.userPreferenceManager.didSetupBackup).thenReturn(true);
    await backupRestoreManager.initialize();
    verify(
      managers.googleSignInWrapper.attemptLightweightAuthentication(),
    ).called(1);
  });

  test("Authentication exits early if already signed in", () async {
    when(managers.userPreferenceManager.didSetupBackup).thenReturn(true);
    await backupRestoreManager.initialize();
    verify(
      managers.googleSignInWrapper.attemptLightweightAuthentication(),
    ).called(1);

    // Verify re-initializing doesn't authenticate user again.
    await backupRestoreManager.initialize();
    verifyNever(
      managers.googleSignInWrapper.attemptLightweightAuthentication(),
    );
  });

  test("UI is not shown on startup if silent authentication fails", () async {
    when(
      managers.googleSignInWrapper.attemptLightweightAuthentication(),
    ).thenAnswer((_) => Future.value(null));
    when(
      managers.googleSignInWrapper.authenticate(),
    ).thenAnswer((_) => Future.value(account));

    await backupRestoreManager.initialize();
    verifyNever(managers.googleSignInWrapper.authenticate());
  });

  test("signIn shows UI if silent authentication fails", () async {
    when(managers.userPreferenceManager.didSetupBackup).thenReturn(false);
    when(
      managers.googleSignInWrapper.attemptLightweightAuthentication(),
    ).thenAnswer((_) => Future.value(null));
    when(
      managers.googleSignInWrapper.authenticate(),
    ).thenAnswer((_) => Future.value(account));
    await backupRestoreManager.initialize();

    await backupRestoreManager.signIn();

    verify(managers.googleSignInWrapper.authenticate()).called(1);
  });

  test("signIn shows UI if lightweight authentication throws", () async {
    when(managers.userPreferenceManager.didSetupBackup).thenReturn(false);
    when(
      managers.googleSignInWrapper.attemptLightweightAuthentication(),
    ).thenThrow(ApiRequestError("invalid_grant"));
    when(
      managers.googleSignInWrapper.authenticate(),
    ).thenAnswer((_) => Future.value(account));
    await backupRestoreManager.initialize();

    await backupRestoreManager.signIn();

    verify(managers.googleSignInWrapper.authenticate()).called(1);
  });

  test(
    "signIn shows an error if interactive sign in never completes",
    () async {
      when(managers.userPreferenceManager.didSetupBackup).thenReturn(false);
      when(
        managers.googleSignInWrapper.attemptLightweightAuthentication(),
      ).thenAnswer((_) => Future.value(null));
      when(
        managers.googleSignInWrapper.authenticate(),
      ).thenAnswer((_) => Completer<GoogleSignInAccount>().future);
      await backupRestoreManager.initialize();

      FakeAsync().run((async) {
        backupRestoreManager.authStream.listen(
          expectAsync1((state) {
            expect(state, BackupRestoreAuthState.error);
          }),
        );
        backupRestoreManager.signIn();
        async.elapse(const Duration(minutes: 1));
      });

      expect(backupRestoreManager.isSignedIn, isFalse);
      verifyNever(managers.userPreferenceManager.setDidSetupBackup(any));
    },
  );

  test("Auth fails without turning off backup", () async {
    when(
      managers.googleSignInWrapper.attemptLightweightAuthentication(),
    ).thenThrow(ApiRequestError("Test Error"));

    backupRestoreManager.authStream.listen(
      expectAsync1((state) {
        expect(state, BackupRestoreAuthState.error);
      }),
    );
    await backupRestoreManager.initialize();

    verifyNever(managers.userPreferenceManager.setDidSetupBackup(any));
  });

  test("Startup network error doesn't turn off backup", () async {
    when(
      managers.googleSignInWrapper.attemptLightweightAuthentication(),
    ).thenThrow(PlatformException(code: "org.openid.appauth.general: -5"));

    await backupRestoreManager.initialize();

    expect(backupRestoreManager.isSignedIn, isFalse);
    verifyNever(managers.userPreferenceManager.setDidSetupBackup(any));
  });

  test("Startup with no cached session doesn't turn off backup", () async {
    when(
      managers.googleSignInWrapper.attemptLightweightAuthentication(),
    ).thenAnswer((_) => Future.value(null));

    await backupRestoreManager.initialize();

    expect(backupRestoreManager.isSignedIn, isFalse);
    verifyNever(managers.userPreferenceManager.setDidSetupBackup(any));
  });

  test("Auth canceled is a no-op", () async {
    when(
      managers.googleSignInWrapper.attemptLightweightAuthentication(),
    ).thenThrow(
      const GoogleSignInException(code: GoogleSignInExceptionCode.canceled),
    );

    backupRestoreManager.authStream.listen(
      expectAsync1((state) {
        expect(state, BackupRestoreAuthState.signedOut);
      }),
    );
    await backupRestoreManager.initialize();
  });

  test("Auth network error is adds network error event", () async {
    when(
      managers.googleSignInWrapper.attemptLightweightAuthentication(),
    ).thenThrow(
      const GoogleSignInException(code: GoogleSignInExceptionCode.interrupted),
    );

    backupRestoreManager.authStream.listen(
      expectAsync1((state) {
        expect(state, BackupRestoreAuthState.networkError);
      }),
    );
    await backupRestoreManager.initialize();
  });

  test("Auth AppAuth network error adds network error event", () async {
    when(
      managers.googleSignInWrapper.attemptLightweightAuthentication(),
    ).thenThrow(PlatformException(code: "org.openid.appauth.general: -5"));

    backupRestoreManager.authStream.listen(
      expectAsync1((state) {
        expect(state, BackupRestoreAuthState.networkError);
      }),
    );
    await backupRestoreManager.initialize();
  });

  test("Auth other PlatformException adds error event", () async {
    when(
      managers.googleSignInWrapper.attemptLightweightAuthentication(),
    ).thenThrow(PlatformException(code: "org.openid.appauth.general: -3"));

    backupRestoreManager.authStream.listen(
      expectAsync1((state) {
        expect(state, BackupRestoreAuthState.error);
      }),
    );
    await backupRestoreManager.initialize();
  });

  test("Auth failed sign in error is still an error", () async {
    when(
      managers.googleSignInWrapper.attemptLightweightAuthentication(),
    ).thenThrow(
      const GoogleSignInException(code: GoogleSignInExceptionCode.unknownError),
    );

    backupRestoreManager.authStream.listen(
      expectAsync1((state) {
        expect(state, BackupRestoreAuthState.error);
      }),
    );
    await backupRestoreManager.initialize();
  });

  test("Stream adds event when auth is successful", () async {
    backupRestoreManager.authStream.listen(
      expectAsync1((state) {
        expect(state, BackupRestoreAuthState.signedIn);
      }),
    );
    await backupRestoreManager.initialize();

    verify(managers.lib.contactInfoManager.setEmail("test@test.com")).called(1);
  });

  test("Logout exits early if already logged out", () async {
    // Use real UserPreferenceManager to test listener.
    UserPreferenceManager.reset();
    UserPreferenceManager.get.setDidSetupBackup(true);

    // Ensure auth fails to currentUser isn't set.
    when(
      managers.googleSignInWrapper.attemptLightweightAuthentication(),
    ).thenThrow(ApiRequestError("Test Error"));

    backupRestoreManager.authStream.listen(
      expectAsync1((state) {
        expect(state, BackupRestoreAuthState.error);
      }),
    );
    await backupRestoreManager.initialize();
    await UserPreferenceManager.get.setDidSetupBackup(false);
    verifyNever(managers.googleSignInWrapper.disconnect());
  });

  test("Stream adds event when sign out is successful", () async {
    // Use real UserPreferenceManager to test listener.
    UserPreferenceManager.reset();
    UserPreferenceManager.get.setDidSetupBackup(true);

    await backupRestoreManager.initialize();

    backupRestoreManager.authStream.listen(
      expectAsync1((state) {
        expect(state, BackupRestoreAuthState.signedOut);
      }),
    );
    await UserPreferenceManager.get.setDidSetupBackup(false);
    verify(managers.googleSignInWrapper.disconnect()).called(1);
    verifyNever(managers.googleSignInWrapper.signOut());
  });

  test("Sign out updates state before disconnect finishes", () async {
    // Use real UserPreferenceManager to test listener.
    UserPreferenceManager.reset();
    UserPreferenceManager.get.setDidSetupBackup(true);
    when(
      managers.googleSignInWrapper.disconnect(),
    ).thenAnswer((_) => Completer<void>().future);

    await backupRestoreManager.initialize();
    expect(backupRestoreManager.isSignedIn, isTrue);

    await UserPreferenceManager.get.setDidSetupBackup(false);
    await untilCalled(managers.googleSignInWrapper.disconnect());
    expect(backupRestoreManager.isSignedIn, isFalse);
    verify(managers.lib.contactInfoManager.setEmail(null)).called(1);
  });

  test("Sign in waits for a pending sign out to finish", () async {
    // Use real UserPreferenceManager to test listener.
    UserPreferenceManager.reset();
    UserPreferenceManager.get.setDidSetupBackup(true);
    final disconnect = Completer<void>();
    when(
      managers.googleSignInWrapper.disconnect(),
    ).thenAnswer((_) => disconnect.future);

    await backupRestoreManager.initialize();
    verify(
      managers.googleSignInWrapper.attemptLightweightAuthentication(),
    ).called(1);

    await UserPreferenceManager.get.setDidSetupBackup(false);
    await untilCalled(managers.googleSignInWrapper.disconnect());
    final signIn = backupRestoreManager.signIn();
    await pumpEventQueue();
    verifyNever(
      managers.googleSignInWrapper.attemptLightweightAuthentication(),
    );

    disconnect.complete();
    await signIn;
    verify(
      managers.googleSignInWrapper.attemptLightweightAuthentication(),
    ).called(1);
    expect(backupRestoreManager.isSignedIn, isTrue);
  });

  test("Sign out signs out locally when disconnect fails", () async {
    // Use real UserPreferenceManager to test listener.
    UserPreferenceManager.reset();
    UserPreferenceManager.get.setDidSetupBackup(true);
    when(
      managers.googleSignInWrapper.disconnect(),
    ).thenAnswer((_) => Future.error(PlatformException(code: "revoke_failed")));

    await backupRestoreManager.initialize();
    await UserPreferenceManager.get.setDidSetupBackup(false);
    await untilCalled(managers.googleSignInWrapper.signOut());

    verify(managers.googleSignInWrapper.signOut()).called(1);
    expect(backupRestoreManager.isSignedIn, isFalse);
  });

  test("Sign out logs an error when signing out locally fails", () async {
    // Use real UserPreferenceManager to test listener.
    UserPreferenceManager.reset();
    UserPreferenceManager.get.setDidSetupBackup(true);
    when(
      managers.googleSignInWrapper.disconnect(),
    ).thenAnswer((_) => Future.error(PlatformException(code: "revoke_failed")));
    when(managers.googleSignInWrapper.signOut()).thenAnswer(
      (_) => Future.error(PlatformException(code: "sign_out_failed")),
    );

    // The preference listener logs in the zone it was added in, so
    // initialize must be captured too.
    expect(
      await capturePrintStatements(() async {
        await backupRestoreManager.initialize();
        await UserPreferenceManager.get.setDidSetupBackup(false);
        await pumpEventQueue();
      }),
      contains(startsWith("E/AL-BackupRestoreManager: Sign out failed")),
    );
    expect(backupRestoreManager.isSignedIn, isFalse);
  });

  test("Auto backup exits if user is free", () async {
    // Use real CatchManager to test listener.
    CatchManager.reset();

    when(managers.lib.subscriptionManager.isFree).thenReturn(true);

    await backupRestoreManager.initialize();

    // Trigger catch update.
    await CatchManager.get.addOrUpdate(Catch(id: randomId()));

    await untilCalled(managers.lib.subscriptionManager.isFree);
    verify(managers.lib.subscriptionManager.isFree).called(1);
    verifyNever(managers.userPreferenceManager.autoBackup);
    verifyNever(managers.userPreferenceManager.lastBackupAt);
  });

  test("Auto backup exits if user isn't signed in", () async {
    // Use real UserPreferenceManager to test listener.
    UserPreferenceManager.reset();
    UserPreferenceManager.get.setDidSetupBackup(true);

    // Use real CatchManager to test listener.
    CatchManager.reset();

    when(managers.lib.subscriptionManager.isFree).thenReturn(false);

    await backupRestoreManager.initialize();

    // Verify sign out.
    backupRestoreManager.authStream.listen(
      expectAsync1((state) {
        expect(state, BackupRestoreAuthState.signedOut);
      }),
    );
    await UserPreferenceManager.get.setDidSetupBackup(false);

    // Trigger catch update.
    await CatchManager.get.addOrUpdate(Catch(id: randomId()));

    await untilCalled(managers.lib.subscriptionManager.isFree);
    verify(managers.lib.subscriptionManager.isFree).called(1);
    verifyNever(managers.userPreferenceManager.autoBackup);
    verifyNever(managers.userPreferenceManager.lastBackupAt);
  });

  test("Auto backup exits if autoBackup isn't set to true", () async {
    // Use real CatchManager to test listener.
    CatchManager.reset();

    when(managers.lib.subscriptionManager.isFree).thenReturn(false);
    when(managers.userPreferenceManager.autoBackup).thenReturn(false);

    await backupRestoreManager.initialize();

    // Trigger catch update.
    await CatchManager.get.addOrUpdate(Catch(id: randomId()));

    await untilCalled(managers.userPreferenceManager.autoBackup);
    verify(managers.userPreferenceManager.autoBackup).called(1);
    verifyNever(managers.userPreferenceManager.lastBackupAt);
  });

  test("Auto backup exits if there's no internet connection", () async {
    // Use real CatchManager to test listener.
    CatchManager.reset();

    when(managers.lib.subscriptionManager.isFree).thenReturn(false);
    when(managers.userPreferenceManager.autoBackup).thenReturn(true);
    when(managers.userPreferenceManager.lastBackupAt).thenReturn(null);
    when(
      managers.lib.ioWrapper.lookup(any),
    ).thenAnswer((_) => Future.value([]));

    backupRestoreManager.progressStream.listen(
      expectAsync1(
        (e) => expect(e.value, BackupRestoreProgressEnum.networkError),
      ),
    );
    await backupRestoreManager.initialize();

    // Trigger catch update.
    await CatchManager.get.addOrUpdate(Catch(id: randomId()));
    await untilCalled(managers.lib.ioWrapper.lookup(any));

    verify(managers.lib.ioWrapper.lookup(any)).called(1);
  });

  test("Auto backup exits if threshold hasn't passed", () async {
    // Use real CatchManager to test listener.
    CatchManager.reset();

    when(managers.lib.subscriptionManager.isFree).thenReturn(false);
    when(managers.userPreferenceManager.autoBackup).thenReturn(true);
    when(managers.userPreferenceManager.lastBackupAt).thenReturn(99999999);
    when(
      managers.lib.ioWrapper.lookup(any),
    ).thenAnswer((_) => Future.value([InternetAddress("192.168.2.211")]));
    managers.lib.stubCurrentTime(dateTimestamp(100000000));

    await backupRestoreManager.initialize();

    // Trigger catch update.
    await CatchManager.get.addOrUpdate(Catch(id: randomId()));

    await untilCalled(managers.userPreferenceManager.lastBackupAt);
    verify(managers.userPreferenceManager.lastBackupAt).called(1);
    verify(managers.lib.timeManager.currentTimestamp).called(1);
    verifyNever(managers.driveApiWrapper.newInstance(any));
  });

  test("Auto backup is invoked", () async {
    // Use real CatchManager to test listener.
    CatchManager.reset();

    when(managers.lib.subscriptionManager.isFree).thenReturn(false);
    when(managers.userPreferenceManager.autoBackup).thenReturn(true);
    when(managers.userPreferenceManager.lastBackupAt).thenReturn(null);
    when(
      managers.lib.ioWrapper.lookup(any),
    ).thenAnswer((_) => Future.value([InternetAddress("192.168.2.211")]));
    managers.lib.stubCurrentTime(dateTimestamp(100000000));

    await backupRestoreManager.initialize();

    // Trigger catch update.
    await CatchManager.get.addOrUpdate(Catch(id: randomId()));
    await untilCalled(managers.lib.ioWrapper.lookup(any));

    await untilCalled(managers.userPreferenceManager.lastBackupAt);
    verify(managers.userPreferenceManager.lastBackupAt).called(1);
    await untilCalled(managers.driveApiWrapper.newInstance(any));
    verify(managers.driveApiWrapper.newInstance(any)).called(1);
  });

  test("Backup or restore exits early if in progress", () async {
    await backupRestoreManager.initialize();

    backupRestoreManager.backup();
    backupRestoreManager.backup();
    await untilCalled(managers.driveApiWrapper.newInstance(any));
    verify(managers.driveApiWrapper.newInstance(any)).called(1);
  });

  test(
    "Backup or restore exits early if authenticating client fails",
    () async {
      when(
        managers.googleSignInWrapper.attemptLightweightAuthentication(),
      ).thenAnswer((_) => Future.value(null));

      await backupRestoreManager.initialize();

      verifyProgressStream([
        BackupRestoreProgressEnum.authenticating,
        BackupRestoreProgressEnum.authClientError,
      ]);
      await backupRestoreManager.backup();
    },
  );

  test(
    "Silent authorization renewal falls back to interactive request",
    () async {
      when(
        authorizationClient.authorizationForScopes(any),
      ).thenThrow(ApiRequestError("invalid_grant"));
      when(authorizationClient.authorizeScopes(any)).thenAnswer(
        (_) => Future.value(
          const GoogleSignInClientAuthorization(accessToken: "new-token"),
        ),
      );
      stubSuccessfulBackup(createDatabase: false);

      await backupRestoreManager.initialize();
      verifyProgressStream([
        BackupRestoreProgressEnum.authenticating,
        BackupRestoreProgressEnum.fetchingFiles,
        BackupRestoreProgressEnum.backingUpData,
        BackupRestoreProgressEnum.backingUpData,
        BackupRestoreProgressEnum.backingUpData,
        BackupRestoreProgressEnum.backingUpData,
        BackupRestoreProgressEnum.backingUpData,
        BackupRestoreProgressEnum.finished,
      ]);

      await backupRestoreManager.backup();

      verify(authorizationClient.authorizeScopes(any)).called(1);
    },
  );

  test("Backup or restore throws ApiRequestError", () async {
    when(driveApi.files).thenThrow(ApiRequestError("Test Error"));

    await backupRestoreManager.initialize();
    verifyProgressStream([
      BackupRestoreProgressEnum.authenticating,
      BackupRestoreProgressEnum.fetchingFiles,
      BackupRestoreProgressEnum.apiRequestError,
    ]);

    expect(
      await capturePrintStatements(backupRestoreManager.backup),
      contains(
        "D/AL-BackupRestoreManager: Unknown backup or restore error: "
        "ApiRequestError - ApiRequestError(message: Test Error)",
      ),
    );
  });

  test("Backup or restore StateError is logged as an error", () async {
    when(driveApi.files).thenThrow(StateError("Test Error"));

    await backupRestoreManager.initialize();
    verifyProgressStream([
      BackupRestoreProgressEnum.authenticating,
      BackupRestoreProgressEnum.fetchingFiles,
      BackupRestoreProgressEnum.apiRequestError,
    ]);

    expect(
      await capturePrintStatements(backupRestoreManager.backup),
      contains(
        "E/AL-BackupRestoreManager: Backup or restore state error "
        "(Bad state: Test Error)",
      ),
    );
  });

  test("Backup or restore throws AccessDeniedException", () async {
    when(driveApi.files).thenThrow(AccessDeniedException(""));

    await backupRestoreManager.initialize();
    verifyProgressStream([
      BackupRestoreProgressEnum.authenticating,
      BackupRestoreProgressEnum.fetchingFiles,
      BackupRestoreProgressEnum.accessDenied,
    ]);
    await backupRestoreManager.backup();

    verify(
      authorizationClient.clearAuthorizationToken(accessToken: "token"),
    ).called(1);
  });

  test("Access denied is notified when clearing the token fails", () async {
    when(driveApi.files).thenThrow(AccessDeniedException(""));
    when(
      authorizationClient.clearAuthorizationToken(
        accessToken: anyNamed("accessToken"),
      ),
    ).thenAnswer((_) => Future.error(PlatformException(code: "failed")));

    await backupRestoreManager.initialize();
    verifyProgressStream([
      BackupRestoreProgressEnum.authenticating,
      BackupRestoreProgressEnum.fetchingFiles,
      BackupRestoreProgressEnum.accessDenied,
    ]);

    expect(
      await capturePrintStatements(backupRestoreManager.backup),
      contains(
        startsWith(
          "E/AL-BackupRestoreManager: Clear authorization token failed",
        ),
      ),
    );
  });

  test(
    "Access denied doesn't clear a token if signed out mid-backup",
    () async {
      // Use real UserPreferenceManager to test listener.
      UserPreferenceManager.reset();
      UserPreferenceManager.get.setDidSetupBackup(true);
      when(driveApi.files).thenThrow(AccessDeniedException(""));

      await backupRestoreManager.initialize();
      when(authorizationClient.authorizationForScopes(any)).thenAnswer((
        _,
      ) async {
        await UserPreferenceManager.get.setDidSetupBackup(false);
        await pumpEventQueue();
        return const GoogleSignInClientAuthorization(accessToken: "token");
      });
      await backupRestoreManager.backup();

      verifyNever(
        authorizationClient.clearAuthorizationToken(
          accessToken: anyNamed("accessToken"),
        ),
      );
      expect(
        backupRestoreManager.lastProgressError?.value,
        BackupRestoreProgressEnum.accessDenied,
      );
    },
  );

  test("User's storage quota is full", () async {
    when(driveApi.files).thenThrow(
      DetailedApiRequestError(
        403,
        "The user's Drive storage quota has been exceeded.",
      ),
    );

    await backupRestoreManager.initialize();
    verifyProgressStream([
      BackupRestoreProgressEnum.authenticating,
      BackupRestoreProgressEnum.fetchingFiles,
      BackupRestoreProgressEnum.storageFull,
    ]);
    await backupRestoreManager.backup();
  });

  test("Normal backup succeeds", () async {
    var filesResource = stubSuccessfulBackup(createDatabase: false);

    await backupRestoreManager.initialize();
    verifyProgressStream([
      BackupRestoreProgressEnum.authenticating,
      BackupRestoreProgressEnum.fetchingFiles,
      BackupRestoreProgressEnum.backingUpData,
      BackupRestoreProgressEnum.backingUpData,
      BackupRestoreProgressEnum.backingUpData,
      BackupRestoreProgressEnum.backingUpData,
      BackupRestoreProgressEnum.backingUpData,
      BackupRestoreProgressEnum.finished,
    ]);

    await backupRestoreManager.backup();

    // Verify only images that don't exist in Google Drive are created.
    var createResult = verify(
      filesResource.create(
        captureAny,
        uploadOptions: anyNamed("uploadOptions"),
        uploadMedia: anyNamed("uploadMedia"),
      ),
    );
    createResult.called(3);
    expect(createResult.captured[0].name, "0.jpg");
    expect(createResult.captured[1].name, "4.jpg");
    expect(createResult.captured[2].name, "5.jpg");

    // Verify database is updated.
    verify(
      filesResource.update(
        any,
        any,
        uploadOptions: anyNamed("uploadOptions"),
        uploadMedia: anyNamed("uploadMedia"),
      ),
    ).called(1);

    verify(managers.userPreferenceManager.setLastBackupAt(any)).called(1);
    expect(backupRestoreManager.isInProgress, isFalse);
  });

  test("Backup skips empty images", () async {
    var filesResource = stubSuccessfulBackup(createDatabase: false);

    var emptyFile = MockFile();
    when(emptyFile.length()).thenAnswer((_) => Future.value(0));
    when(managers.lib.ioWrapper.file("4$imgExt")).thenReturn(emptyFile);

    await backupRestoreManager.initialize();
    verifyProgressStream([
      BackupRestoreProgressEnum.authenticating,
      BackupRestoreProgressEnum.fetchingFiles,
      BackupRestoreProgressEnum.backingUpData,
      BackupRestoreProgressEnum.backingUpData,
      BackupRestoreProgressEnum.backingUpData,
      BackupRestoreProgressEnum.backingUpData,
      BackupRestoreProgressEnum.finished,
    ]);

    expect(
      await capturePrintStatements(backupRestoreManager.backup),
      contains("W/AL-BackupRestoreManager: Skipping empty image: 4.jpg"),
    );

    var createResult = verify(
      filesResource.create(
        captureAny,
        uploadOptions: anyNamed("uploadOptions"),
        uploadMedia: anyNamed("uploadMedia"),
      ),
    );
    createResult.called(2);
    expect(createResult.captured[0].name, "0.jpg");
    expect(createResult.captured[1].name, "5.jpg");

    verify(managers.userPreferenceManager.setLastBackupAt(any)).called(1);
  });

  test("Backup skips only images whose file name is backed up", () async {
    var filesResource = stubSuccessfulBackup(createDatabase: false);

    // "11.jpg" contains the backed up "1.jpg", but is a different image.
    when(
      managers.imageManager.imageFiles,
    ).thenAnswer((_) => Future.value(["images/1$imgExt", "images/11$imgExt"]));

    await backupRestoreManager.initialize();
    await backupRestoreManager.backup();

    var createResult = verify(
      filesResource.create(
        captureAny,
        uploadOptions: anyNamed("uploadOptions"),
        uploadMedia: anyNamed("uploadMedia"),
      ),
    );
    createResult.called(1);
    expect(createResult.captured.single.name, "11.jpg");
  });

  test("Backup with creating database file", () async {
    var filesResource = stubSuccessfulBackup(createDatabase: true);

    await backupRestoreManager.initialize();
    verifyProgressStream([
      BackupRestoreProgressEnum.authenticating,
      BackupRestoreProgressEnum.fetchingFiles,
      BackupRestoreProgressEnum.backingUpData,
      BackupRestoreProgressEnum.backingUpData,
      BackupRestoreProgressEnum.backingUpData,
      BackupRestoreProgressEnum.backingUpData,
      BackupRestoreProgressEnum.backingUpData,
      BackupRestoreProgressEnum.finished,
    ]);

    await backupRestoreManager.backup();

    // Verify database was created.
    var createResult = verify(
      filesResource.create(
        captureAny,
        uploadOptions: anyNamed("uploadOptions"),
        uploadMedia: anyNamed("uploadMedia"),
      ),
    );
    createResult.called(4);
    expect(createResult.captured[0].name, "anglerslog.db");
  });

  test("Backup only notifies progress when the percentage changes", () async {
    stubSuccessfulBackup(createDatabase: false);
    when(managers.imageManager.imageFiles).thenAnswer(
      (_) => Future.value(List.generate(200, (i) => "images/a$i$imgExt")),
    );

    await backupRestoreManager.initialize();
    final percentages = <int?>[];
    backupRestoreManager.progressStream
        .where((e) => e.value == BackupRestoreProgressEnum.backingUpData)
        .listen((e) => percentages.add(e.percentage));

    await backupRestoreManager.backup();
    // Progress events are delivered asynchronously.
    await pumpEventQueue();
    // 200 uploads, but only one event per whole percentage.
    expect(percentages, List.generate(101, (i) => i));
  });

  test("Backup limits the number of concurrent uploads", () async {
    final uploads = stubPendingUploads(imageCount: 10);

    await backupRestoreManager.initialize();
    final backup = backupRestoreManager.backup();
    await pumpEventQueue();
    expect(uploads.length, 8);

    for (var upload in uploads) {
      upload.complete(File());
    }
    await pumpEventQueue();
    expect(uploads.length, 10);

    for (var upload in uploads.sublist(8)) {
      upload.complete(File());
    }
    await backup;
    verify(managers.userPreferenceManager.setLastBackupAt(any)).called(1);
  });

  test("Backup doesn't start new uploads after an upload fails", () async {
    final uploads = stubPendingUploads(imageCount: 10);

    await backupRestoreManager.initialize();
    final backup = backupRestoreManager.backup();
    await pumpEventQueue();
    expect(uploads.length, 8);

    uploads.first.completeError(ApiRequestError("Test Error"));
    await pumpEventQueue();
    for (var upload in uploads.sublist(1)) {
      upload.complete(File());
    }
    await backup;

    expect(uploads.length, 8);
    expect(
      backupRestoreManager.lastProgressError?.value,
      BackupRestoreProgressEnum.apiRequestError,
    );
    verifyNever(managers.userPreferenceManager.setLastBackupAt(any));
  });

  test("Backup fails when uploads stall", () async {
    final uploads = stubPendingUploads(imageCount: 10);
    await backupRestoreManager.initialize();

    FakeAsync().run((async) {
      backupRestoreManager.backup();
      async.flushMicrotasks();
      expect(uploads.length, 8);

      // Fetching files was progress, so the first timeout is skipped.
      async.elapse(const Duration(minutes: 3, seconds: 59));
      expect(backupRestoreManager.isInProgress, isTrue);
      verifyNever(httpClient.close());

      async.elapse(const Duration(seconds: 1));
      expect(backupRestoreManager.isInProgress, isFalse);
    });

    final error = backupRestoreManager.lastProgressError;
    expect(error?.value, BackupRestoreProgressEnum.apiRequestError);
    expect(error?.apiError, isA<TimeoutException>());
    verify(httpClient.close()).called(1);
    verifyNever(managers.userPreferenceManager.setLastBackupAt(any));
  });

  test("Stalled backup isn't recorded when uploads finish later", () async {
    final uploads = stubPendingUploads(imageCount: 1);
    await backupRestoreManager.initialize();

    FakeAsync().run((async) {
      backupRestoreManager.backup();
      async.elapse(const Duration(minutes: 4));
      expect(backupRestoreManager.isInProgress, isFalse);

      uploads.single.complete(File());
      async.elapse(const Duration(minutes: 4));
    });

    expect(
      backupRestoreManager.lastProgressError?.apiError,
      isA<TimeoutException>(),
    );
    verifyNever(managers.userPreferenceManager.setLastBackupAt(any));
    verify(httpClient.close()).called(1);
  });

  test("Backup doesn't stall while uploads keep finishing", () async {
    final uploads = stubPendingUploads(imageCount: 10);
    await backupRestoreManager.initialize();

    FakeAsync().run((async) {
      backupRestoreManager.backup();
      async.flushMicrotasks();

      for (var i = 0; i < 10; i++) {
        async.elapse(const Duration(minutes: 1, seconds: 30));
        uploads[i].complete(File());
        async.flushMicrotasks();
      }
    });

    expect(backupRestoreManager.isInProgress, isFalse);
    expect(backupRestoreManager.hasLastProgressError, isFalse);
    verify(managers.userPreferenceManager.setLastBackupAt(any)).called(1);
  });

  test("Restore fails when a download stalls", () async {
    var filesResource = stubRestore();
    when(
      filesResource.get(any, downloadOptions: anyNamed("downloadOptions")),
    ).thenAnswer((_) => Completer<Object>().future);
    await backupRestoreManager.initialize();

    FakeAsync().run((async) {
      backupRestoreManager.restore();
      async.elapse(const Duration(minutes: 4));
    });

    expect(backupRestoreManager.isInProgress, isFalse);
    expect(
      backupRestoreManager.lastProgressError?.apiError,
      isA<TimeoutException>(),
    );
    verifyNever(managers.app.init(isStartup: false));
  });

  test("Stalled restore doesn't reload data when it finishes later", () async {
    var filesResource = stubRestore();
    // Created in the stub, so it completes in FakeAsync's zone.
    Completer<Object>? download;
    when(
      filesResource.get(any, downloadOptions: anyNamed("downloadOptions")),
    ).thenAnswer((_) => (download ??= Completer<Object>()).future);
    final imageFile = mockFileForDownload();
    when(managers.imageManager.imageFile(any)).thenReturn(imageFile);
    await backupRestoreManager.initialize();

    FakeAsync().run((async) {
      backupRestoreManager.restore();
      async.elapse(const Duration(minutes: 4));
      expect(backupRestoreManager.isInProgress, isFalse);
      download!.complete(Media(const Stream.empty(), 0));
      async.elapse(const Duration(minutes: 4));
    });

    expect(
      backupRestoreManager.lastProgressError?.apiError,
      isA<TimeoutException>(),
    );
    verifyNever(managers.app.init(isStartup: false));
  });

  test("Restore doesn't stall while a download receives data", () async {
    var filesResource = stubRestore();
    final download = StreamController<List<int>>();
    when(
      filesResource.get("abc123", downloadOptions: anyNamed("downloadOptions")),
    ).thenAnswer((_) => Future.value(Media(download.stream, 3)));

    final mockFile = mockFileForDownload(drainsStream: true);
    when(managers.lib.ioWrapper.file(any)).thenReturn(mockFile);
    when(managers.imageManager.imageFile(any)).thenReturn(mockFile);
    await backupRestoreManager.initialize();

    FakeAsync().run((async) {
      backupRestoreManager.restore();
      for (var i = 0; i < 3; i++) {
        async.elapse(const Duration(minutes: 1, seconds: 30));
        download.add([i]);
      }
      download.close();
      async.elapse(const Duration(minutes: 1, seconds: 30));
    });

    expect(backupRestoreManager.hasLastProgressError, isFalse);
    verify(managers.app.init(isStartup: false)).called(1);
  });

  test("Restore doesn't stall while reloading data", () async {
    stubRestore();
    final imageFile = mockFileForDownload();
    when(managers.imageManager.imageFile(any)).thenReturn(imageFile);
    await backupRestoreManager.initialize();

    FakeAsync().run((async) {
      when(
        managers.app.init(isStartup: false),
      ).thenAnswer((_) => Future.delayed(const Duration(minutes: 3)));
      backupRestoreManager.restore();
      async.elapse(const Duration(minutes: 3));
    });

    expect(backupRestoreManager.isInProgress, isFalse);
    expect(backupRestoreManager.hasLastProgressError, isFalse);
  });

  test("Restore exist early if database file can't be found", () async {
    var fileList = MockFileList();
    when(fileList.files).thenReturn([]);
    when(fileList.nextPageToken).thenReturn(null);

    var filesResource = MockFilesResource();
    when(
      filesResource.list(
        $fields: anyNamed("\$fields"),
        spaces: anyNamed("spaces"),
        pageToken: anyNamed("pageToken"),
        pageSize: anyNamed("pageSize"),
      ),
    ).thenAnswer((_) => Future.value(fileList));

    when(driveApi.files).thenReturn(filesResource);

    await backupRestoreManager.initialize();
    verifyProgressStream([
      BackupRestoreProgressEnum.authenticating,
      BackupRestoreProgressEnum.fetchingFiles,
      BackupRestoreProgressEnum.databaseFileNotFound,
    ]);
    await backupRestoreManager.restore();
  });

  test("A normal restore is successful", () async {
    var filesResource = stubRestore(localImages: ["images/2$imgExt"]);

    var mockFile1 = mockFileForDownload();
    when(managers.imageManager.imageFile("1$imgExt")).thenReturn(mockFile1);
    var mockFile2 = mockFileForDownload();
    when(managers.imageManager.imageFile("2$imgExt")).thenReturn(mockFile2);
    var mockFile3 = mockFileForDownload();
    when(managers.imageManager.imageFile("3$imgExt")).thenReturn(mockFile3);

    await backupRestoreManager.initialize();
    verifyProgressStream([
      BackupRestoreProgressEnum.authenticating,
      BackupRestoreProgressEnum.fetchingFiles,
      BackupRestoreProgressEnum.restoringDatabase,
      BackupRestoreProgressEnum.restoringImages,
      BackupRestoreProgressEnum.restoringImages,
      BackupRestoreProgressEnum.restoringImages,
      BackupRestoreProgressEnum.reloadingData,
      BackupRestoreProgressEnum.finished,
    ]);

    await backupRestoreManager.restore();

    var createResult = verify(
      filesResource.get(
        captureAny,
        downloadOptions: anyNamed("downloadOptions"),
      ),
    );
    createResult.called(3);
    expect(createResult.captured[0], "abc123");
    expect(createResult.captured[1], "1");
    expect(createResult.captured[2], "3");

    verify(mockFile1.openWrite().close()).called(1);
    verifyNever(mockFile1.delete());

    // Only images in the local listing have their length read.
    verifyNever(mockFile1.length());
    verify(mockFile2.length()).called(1);

    verify(managers.app.init(isStartup: false)).called(1);
    expect(backupRestoreManager.isInProgress, isFalse);
  });

  test(
    "Restore replaces the database after everything is downloaded",
    () async {
      var filesResource = stubRestore();
      final imageFile = mockFileForDownload();
      when(managers.imageManager.imageFile(any)).thenReturn(imageFile);

      await backupRestoreManager.initialize();
      await backupRestoreManager.restore();

      verify(managers.lib.ioWrapper.file("path/to/$databaseName.download"));
      verifyInOrder([
        filesResource.get(
          "abc123",
          downloadOptions: anyNamed("downloadOptions"),
        ),
        filesResource.get("3", downloadOptions: anyNamed("downloadOptions")),
        managers.localDatabaseManager.replaceDatabase(any),
        managers.app.init(isStartup: false),
      ]);
    },
  );

  test("Restore keeps the current database when an image fails", () async {
    var filesResource = stubRestore();
    when(
      filesResource.get("2", downloadOptions: anyNamed("downloadOptions")),
    ).thenAnswer((_) => Future.error(ApiRequestError("Test Error")));
    final newDatabase = mockFileForDownload();
    when(newDatabase.exists()).thenAnswer((_) => Future.value(true));
    when(managers.lib.ioWrapper.file(any)).thenReturn(newDatabase);
    final imageFile = mockFileForDownload();
    when(managers.imageManager.imageFile(any)).thenReturn(imageFile);

    await backupRestoreManager.initialize();
    await backupRestoreManager.restore();

    expect(
      backupRestoreManager.lastProgressError?.apiError,
      isA<ApiRequestError>(),
    );
    expect(backupRestoreManager.isInProgress, isFalse);
    verify(newDatabase.delete()).called(1);
    verifyNever(managers.localDatabaseManager.closeAndDeleteDatabase());
    verifyNever(managers.localDatabaseManager.replaceDatabase(any));
    verifyNever(managers.app.init(isStartup: false));
  });

  test("Restore fails when the database can't be replaced", () async {
    stubRestore();
    final imageFile = mockFileForDownload();
    when(managers.imageManager.imageFile(any)).thenReturn(imageFile);
    when(
      managers.localDatabaseManager.replaceDatabase(any),
    ).thenAnswer((_) => Future.error(PlatformException(code: "open_failed")));

    await backupRestoreManager.initialize();
    await backupRestoreManager.restore();

    expect(
      backupRestoreManager.lastProgressError?.apiError,
      isA<PlatformException>(),
    );
    expect(backupRestoreManager.isInProgress, isFalse);
    verifyNever(managers.app.init(isStartup: false));
  });

  test("Restore downloads empty images that already exist", () async {
    var filesResource = stubRestore(
      localImages: ["images/1$imgExt", "images/2$imgExt", "images/3$imgExt"],
    );

    var mockFile1 = mockFileForDownload();
    when(managers.imageManager.imageFile("1$imgExt")).thenReturn(mockFile1);
    var mockFile2 = mockFileForDownload(length: 0);
    when(managers.imageManager.imageFile("2$imgExt")).thenReturn(mockFile2);
    var mockFile3 = mockFileForDownload();
    when(managers.imageManager.imageFile("3$imgExt")).thenReturn(mockFile3);

    await backupRestoreManager.initialize();
    await backupRestoreManager.restore();

    var getResult = verify(
      filesResource.get(
        captureAny,
        downloadOptions: anyNamed("downloadOptions"),
      ),
    );
    getResult.called(2);
    expect(getResult.captured[0], "abc123");
    expect(getResult.captured[1], "2");
  });

  test("Restore notifies 0% when every image already exists", () async {
    var filesResource = stubRestore(
      localImages: ["images/1$imgExt", "images/2$imgExt", "images/3$imgExt"],
    );
    var mockFile = mockFileForDownload();
    when(managers.imageManager.imageFile(any)).thenReturn(mockFile);

    await backupRestoreManager.initialize();
    final percentages = <int?>[];
    backupRestoreManager.progressStream
        .where((e) => e.value == BackupRestoreProgressEnum.restoringImages)
        .listen((e) => percentages.add(e.percentage));

    await backupRestoreManager.restore();
    // Progress events are delivered asynchronously.
    await pumpEventQueue();

    expect(percentages, [0]);
    // Only the database is downloaded.
    verify(
      filesResource.get(any, downloadOptions: anyNamed("downloadOptions")),
    ).called(1);
    verify(managers.app.init(isStartup: false)).called(1);
  });

  test("Restore deletes partial files when a download fails", () async {
    stubRestore();

    var mockIOSink = MockIOSink();
    when(
      mockIOSink.addStream(any),
    ).thenAnswer((_) => Future.error(ApiRequestError("Test Error")));
    when(mockIOSink.close()).thenAnswer((_) => Future.value());
    var mockDatabase = MockFile();
    when(mockDatabase.openWrite()).thenReturn(mockIOSink);
    when(mockDatabase.delete()).thenAnswer((_) => Future.value(mockDatabase));
    when(managers.lib.ioWrapper.file(any)).thenReturn(mockDatabase);

    await backupRestoreManager.initialize();
    verifyProgressStream([
      BackupRestoreProgressEnum.authenticating,
      BackupRestoreProgressEnum.fetchingFiles,
      BackupRestoreProgressEnum.restoringDatabase,
      BackupRestoreProgressEnum.apiRequestError,
    ]);
    await backupRestoreManager.restore();

    verify(mockIOSink.close()).called(1);
    verify(mockDatabase.delete()).called(1);
    verifyNever(managers.localDatabaseManager.closeAndDeleteDatabase());
    verifyNever(managers.localDatabaseManager.replaceDatabase(any));
  });

  test("Fetch files in multiple batches", () async {
    when(
      managers.localDatabaseManager.databasePath(),
    ).thenReturn("path/to/$databaseName");
    var mockDatabase = mockFileForDownload();
    when(managers.lib.ioWrapper.file(any)).thenReturn(mockDatabase);

    String? nextPageToken;
    var batchNumber = 0;
    var fileList = MockFileList();
    when(fileList.files).thenAnswer((_) {
      List<File> result = [];
      for (var i = 0; i < 5; i++) {
        result.add(File(name: "$i$imgExt"));
      }
      if (batchNumber == 3) {
        result.add(File(id: "db-id", name: databaseName));
      }
      return result;
    });
    when(fileList.nextPageToken).thenAnswer((_) => nextPageToken);

    var filesResource = MockFilesResource();
    when(
      filesResource.list(
        $fields: anyNamed("\$fields"),
        spaces: anyNamed("spaces"),
        pageToken: anyNamed("pageToken"),
        pageSize: anyNamed("pageSize"),
      ),
    ).thenAnswer((_) {
      nextPageToken = ++batchNumber == 3 ? null : "random_token";
      return Future.value(fileList);
    });
    when(
      filesResource.get(any, downloadOptions: anyNamed("downloadOptions")),
    ).thenAnswer((_) => Future.value(Media(const Stream.empty(), 0)));

    when(driveApi.files).thenReturn(filesResource);

    when(managers.imageManager.imageFiles).thenAnswer(
      (_) => Future.value(List.generate(5, (i) => "images/$i$imgExt")),
    );
    var mockFile = MockFile();
    when(mockFile.length()).thenAnswer((_) => Future.value(1));
    when(managers.imageManager.imageFile(any)).thenReturn(mockFile);

    await backupRestoreManager.initialize();
    await backupRestoreManager.restore();

    // 15 calls, one for each 5 item batch.
    verify(managers.imageManager.imageFile(any)).called(15);
  });

  test("Fetch files skips non-image and non-database files", () async {
    when(
      managers.localDatabaseManager.databasePath(),
    ).thenReturn("path/to/anglerslog.db");
    var mockDatabase = mockFileForDownload();
    when(managers.lib.ioWrapper.file(any)).thenReturn(mockDatabase);

    var fileList = MockFileList();
    when(fileList.files).thenReturn([
      File(id: "1", name: "1$imgExt"),
      File(id: "2", name: "2$imgExt"),
      File(id: "5", name: "2.zip"),
      File(id: "3", name: "3$imgExt"),
      File(id: "6", name: "2.doc"),
      File(id: "abc123", name: databaseName),
    ]);
    when(fileList.nextPageToken).thenReturn(null);

    var filesResource = MockFilesResource();
    when(
      filesResource.list(
        $fields: anyNamed("\$fields"),
        spaces: anyNamed("spaces"),
        pageToken: anyNamed("pageToken"),
        pageSize: anyNamed("pageSize"),
      ),
    ).thenAnswer((_) => Future.value(fileList));
    when(
      filesResource.get(any, downloadOptions: anyNamed("downloadOptions")),
    ).thenAnswer((_) => Future.value(Media(const Stream.empty(), 0)));

    when(driveApi.files).thenReturn(filesResource);

    when(managers.imageManager.imageFiles).thenAnswer((_) => Future.value([]));
    var mockFile = mockFileForDownload();
    when(managers.imageManager.imageFile(any)).thenReturn(mockFile);

    await backupRestoreManager.initialize();
    await backupRestoreManager.restore();

    verify(managers.imageManager.imageFile(any)).called(3);
  });

  test("Notify error sets in-progress to false", () async {
    when(
      managers.googleSignInWrapper.attemptLightweightAuthentication(),
    ).thenThrow(ApiRequestError("Test Error"));

    await backupRestoreManager.initialize();
    expect(backupRestoreManager.isInProgress, isFalse);
  });

  test("Notify signed out exits early if signed in", () async {
    await backupRestoreManager.initialize(); // Sign in.
    backupRestoreManager.notifySignedOutIfNeeded();
    expect(backupRestoreManager.hasLastProgressError, isFalse);
  });

  test("Notify signed out exits early if auto-backup not set", () async {
    when(
      managers.googleSignInWrapper.attemptLightweightAuthentication(),
    ).thenThrow(ApiRequestError("Test Error"));
    when(managers.userPreferenceManager.autoBackup).thenReturn(false);

    await backupRestoreManager.initialize();
    backupRestoreManager.notifySignedOutIfNeeded();
    verify(managers.userPreferenceManager.autoBackup).called(1);
    expect(backupRestoreManager.hasLastProgressError, isFalse);
  });

  test("Notify signed out event", () async {
    when(
      managers.googleSignInWrapper.attemptLightweightAuthentication(),
    ).thenThrow(ApiRequestError("Test Error"));
    when(managers.userPreferenceManager.autoBackup).thenReturn(true);

    await backupRestoreManager.initialize();

    verifyProgressStream([
      BackupRestoreProgressEnum.signedOut,
      BackupRestoreProgressEnum.cleared,
    ]);
    backupRestoreManager.notifySignedOutIfNeeded();
    expect(backupRestoreManager.hasLastProgressError, isTrue);

    // Clear error.
    backupRestoreManager.clearLastProgressError();
    expect(backupRestoreManager.hasLastProgressError, isFalse);
  });

  test("Clear last error exits early if error isn't set", () async {
    var called = false;
    backupRestoreManager.progressStream.listen(
      expectAsync1((_) => called = true, count: 0),
    );

    backupRestoreManager.clearLastProgressError();
    expect(backupRestoreManager.hasLastProgressError, isFalse);
    expect(called, isFalse);
  });
}
