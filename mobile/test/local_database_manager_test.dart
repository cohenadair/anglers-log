import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/local_database_manager.dart';
import 'package:mobile/utils/protobuf_utils.dart';
import 'package:mockito/mockito.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite/utils/utils.dart';

import 'mocks/mocks.dart';
import 'mocks/mocks.mocks.dart';
import 'mocks/stubbed_managers.dart';

void main() {
  late StubbedManagers managers;
  late MockDatabase database;

  late LocalDatabaseManager databaseManager;

  setUp(() async {
    managers = StubbedManagers.create();
    database = MockDatabase();

    databaseManager = LocalDatabaseManager();
    await databaseManager.init(database: database);
  });

  /// Stubs a current database containing "old", and returns a new database file
  /// containing "new". Opening the database fails if its content is in
  /// [invalidContent]. Uses real files, so tests verify what's on disk.
  Future<File> stubReplace({String? invalidContent}) async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final dir = await Directory.systemTemp.createTemp("local_database");
    addTearDown(() => dir.delete(recursive: true));

    final current = File("${dir.path}/2.0/anglerslog.db");
    await current.create(recursive: true);
    await current.writeAsString("old");
    when(database.path).thenReturn(current.path);
    when(
      managers.lib.ioWrapper.file(any),
    ).thenAnswer((invocation) => File(invocation.positionalArguments.first));

    databaseFactory = databaseFactorySqflitePlugin;
    addTearDown(() => databaseFactory = null);
    // Cached by sqflite, so it must be set for each test.
    await databaseFactory.setDatabasesPath(dir.path);

    const channel = MethodChannel("com.tekartik.sqflite");
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case "openDatabase":
          if (await current.readAsString() == invalidContent) {
            throw PlatformException(code: "sqlite_error", message: "Invalid");
          }
          return {"id": 1};
        case "query":
          // The database version.
          return {
            "columns": ["user_version"],
            "rows": [
              [9],
            ],
          };
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final newDatabase = File("${current.path}.download");
    return newDatabase.writeAsString("new");
  }

  /// Verifies the open database has [content], and no other files are left.
  void verifyOnlyDatabase(String content) {
    final file = File(databaseManager.databasePath());
    expect(file.readAsStringSync(), content);
    expect(file.parent.listSync().map((e) => e.path), [file.path]);
  }

  test("initialize closes DB if already open", () async {
    await databaseManager.init(database: database);
    verify(database.close()).called(1);
  });

  test("insertOrReplace single", () async {
    when(
      database.insert(
        any,
        any,
        conflictAlgorithm: anyNamed("conflictAlgorithm"),
      ),
    ).thenAnswer((_) => Future.value(1));

    expect(await databaseManager.insertOrReplace("Any", {}), isTrue);
    verify(
      database.insert(
        any,
        any,
        conflictAlgorithm: anyNamed("conflictAlgorithm"),
      ),
    ).called(1);
  });

  test("insertOrReplace batch", () async {
    var batch = MockBatch();
    when(
      batch.insert(any, any, conflictAlgorithm: anyNamed("conflictAlgorithm")),
    ).thenAnswer((_) => Future.value(null));

    expect(await databaseManager.insertOrReplace("Any", {}, batch), isTrue);

    verifyNever(
      database.insert(
        any,
        any,
        conflictAlgorithm: anyNamed("conflictAlgorithm"),
      ),
    );

    verify(
      batch.insert(any, any, conflictAlgorithm: anyNamed("conflictAlgorithm")),
    ).called(1);
  });

  test("deleteEntity single success", () async {
    when(managers.lib.ioWrapper.isAndroid).thenReturn(true);

    when(
      database.delete(
        any,
        where: anyNamed("where"),
        whereArgs: anyNamed("whereArgs"),
      ),
    ).thenAnswer((_) => Future.value(1));

    expect(await databaseManager.deleteEntity(randomId(), "Any"), isTrue);
    verify(
      database.delete(
        any,
        where: anyNamed("where"),
        whereArgs: anyNamed("whereArgs"),
      ),
    ).called(1);
  });

  test("deleteEntity single failure", () async {
    when(managers.lib.ioWrapper.isAndroid).thenReturn(true);

    when(
      database.delete(
        any,
        where: anyNamed("where"),
        whereArgs: anyNamed("whereArgs"),
      ),
    ).thenAnswer((_) => Future.value(0));

    expect(await databaseManager.deleteEntity(randomId(), "Any"), isFalse);
    verify(
      database.delete(
        any,
        where: anyNamed("where"),
        whereArgs: anyNamed("whereArgs"),
      ),
    ).called(1);
  });

  test("deleteEntity batch", () async {
    when(managers.lib.ioWrapper.isAndroid).thenReturn(true);

    var batch = MockBatch();
    when(
      batch.delete(
        any,
        where: anyNamed("where"),
        whereArgs: anyNamed("whereArgs"),
      ),
    ).thenAnswer((_) => Future.value(1));

    expect(
      await databaseManager.deleteEntity(randomId(), "Any", batch),
      isTrue,
    );
    verifyNever(
      database.delete(
        any,
        where: anyNamed("where"),
        whereArgs: anyNamed("whereArgs"),
      ),
    );
  });

  test("Hex functions used for Android delete queries", () async {
    when(
      database.delete(
        any,
        where: anyNamed("where"),
        whereArgs: anyNamed("whereArgs"),
      ),
    ).thenAnswer((_) => Future.value(0));

    when(managers.lib.ioWrapper.isAndroid).thenReturn(true);

    var id = randomId();
    await databaseManager.deleteEntity(id, "test");

    var result = verify(
      database.delete(
        any,
        where: captureAnyNamed("where"),
        whereArgs: captureAnyNamed("whereArgs"),
      ),
    );
    result.called(1);

    String where = result.captured[0];
    String? whereArgs = result.captured[1].first;
    expect(where.contains("hex"), isTrue);
    expect(whereArgs, hex(id.uint8List));
  });

  test("Hex functions not used for iOS delete queries", () async {
    when(
      database.delete(
        any,
        where: anyNamed("where"),
        whereArgs: anyNamed("whereArgs"),
      ),
    ).thenAnswer((_) => Future.value(0));

    when(managers.lib.ioWrapper.isAndroid).thenReturn(false);

    var id = randomId();
    await databaseManager.deleteEntity(id, "test");

    var result = verify(
      database.delete(
        any,
        where: captureAnyNamed("where"),
        whereArgs: captureAnyNamed("whereArgs"),
      ),
    );
    result.called(1);

    String where = result.captured[0];
    Uint8List? whereArgs = result.captured[1].first;
    expect(where.contains("hex"), isFalse);
    expect(whereArgs, id.uint8List);
  });

  test("replaceDatabase opens the new database", () async {
    await databaseManager.replaceDatabase(await stubReplace());

    verify(database.close()).called(1);
    verifyOnlyDatabase("new");

    // Verify the old, closed database isn't used.
    await databaseManager.init(database: database);
    verifyNever(database.close());
  });

  test("replaceDatabase restores old database if new one can't open", () async {
    final newDatabase = await stubReplace(invalidContent: "new");

    await expectLater(
      databaseManager.replaceDatabase(newDatabase),
      throwsA(isA<DatabaseException>()),
    );
    verifyOnlyDatabase("old");

    // Verify the old database was reopened.
    await databaseManager.init(database: database);
    verify(database.close()).called(1);
  });

  test("replaceDatabase keeps old database if it can't be copied", () async {
    final newDatabase = await stubReplace();
    final path = database.path;
    final current = MockFile();
    when(
      current.copy(any),
    ).thenAnswer((_) => Future.error(const FileSystemException("Full")));
    when(managers.lib.ioWrapper.file(path)).thenReturn(current);

    await expectLater(
      databaseManager.replaceDatabase(newDatabase),
      throwsA(isA<FileSystemException>()),
    );
    expect(File(path).readAsStringSync(), "old");
  });

  test("replaceDatabase succeeds if old database can't be deleted", () async {
    final newDatabase = await stubReplace();
    final path = database.path;
    final old = MockFile();
    when(old.path).thenReturn("$path.old");
    when(
      old.delete(),
    ).thenAnswer((_) => Future.error(const FileSystemException("Busy")));
    when(managers.lib.ioWrapper.file("$path.old")).thenReturn(old);

    await databaseManager.replaceDatabase(newDatabase);
    expect(File(path).readAsStringSync(), "new");
  });
}
