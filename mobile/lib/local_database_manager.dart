import 'dart:async';
import 'dart:io';

import 'package:adair_flutter_lib/utils/log.dart';
import 'package:adair_flutter_lib/wrappers/io_wrapper.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite/utils/utils.dart';

import 'app_manager.dart';
import 'database/sqlite_open_helper.dart';
import 'model/gen/anglers_log.pb.dart';
import 'utils/protobuf_utils.dart';

class LocalDatabaseManager {
  static var _instance = LocalDatabaseManager._();

  static LocalDatabaseManager get get => _instance;

  @visibleForTesting
  static void set(LocalDatabaseManager manager) => _instance = manager;

  @visibleForTesting
  static void reset() => _instance = LocalDatabaseManager._();

  LocalDatabaseManager._();

  final _log = const Log("DataManager");

  late Database _database;
  var _initialized = false;

  @protected
  LocalDatabaseManager();

  Future<void> init({Database? database}) async {
    // Use an initialized flag here because Dart doesn't have a way to check if
    // a late variable has been initialized, and null isn't a valid value for
    // _database.
    if (_initialized) {
      await _database.close();
    }
    _database = database ?? (await openDb());
    _initialized = true;
  }

  Future<void> closeAndDeleteDatabase() async {
    await _database.close();
    await deleteDb();
  }

  /// Closes and deletes the current database. Then, creates a new one, opens
  /// it, and re-initializes [AppManager].
  Future<void> resetDatabase() async {
    await closeAndDeleteDatabase();
    _database = await openDb();
    await AppManager.get.init(isStartup: false);
  }

  /// Replaces the current database with [newDatabase], and opens it. If that
  /// fails, the current database is put back and reopened, and the error is
  /// rethrown.
  Future<void> replaceDatabase(File newDatabase) async {
    final path = databasePath();
    final oldDatabase = IoWrapper.get.file("$path.old");
    var isOldDatabaseCopied = false;

    await _database.close();
    try {
      // Copied, rather than moved, so there's a database at [path] even if the
      // app is killed partway through.
      await IoWrapper.get.file(path).copy(oldDatabase.path);
      isOldDatabaseCopied = true;
      await newDatabase.rename(path);
      _database = await openDb();
    } catch (error, stackTrace) {
      _log.e(
        error,
        reason: "Failed to replace database",
        stackTrace: stackTrace,
      );
      if (isOldDatabaseCopied) {
        await oldDatabase.rename(path);
      }
      _database = await openDb();
      rethrow;
    }

    // The new database is already in use, so don't fail if this does. A file
    // that's left behind is overwritten next time.
    try {
      await oldDatabase.delete();
    } catch (error, stackTrace) {
      _log.e(
        error,
        reason: "Failed to delete old database",
        stackTrace: stackTrace,
      );
    }
  }

  String databasePath() => _database.path;

  /// Returns `true` if values were successfully added or replaced.
  Future<bool> insertOrReplace(
    String tableName,
    Map<String, dynamic> values, [
    Batch? batch,
  ]) async {
    var conflict = ConflictAlgorithm.replace;

    if (batch == null) {
      return (await _database.insert(
            tableName,
            values,
            conflictAlgorithm: conflict,
          )) >
          0;
    } else {
      batch.insert(tableName, values, conflictAlgorithm: conflict);
      return true;
    }
  }

  /// Returns `true` if at least one row was removed.
  Future<bool> delete(
    String table, {
    String? where,
    List<dynamic>? whereArgs,
  }) async {
    return await _database.delete(table, where: where, whereArgs: whereArgs) >
        0;
  }

  /// Allows a raw query to be sent to the database.
  Future<List<Map<String, dynamic>>> query(String sql, [List<dynamic>? args]) {
    return _database.rawQuery(sql, args);
  }

  /// Deletes a given [Entity] from the given [tableName].
  Future<bool> deleteEntity(
    Id entityId,
    String tableName, [
    Batch? batch,
  ]) async {
    // For details on the hex requirement, see
    // https://github.com/tekartik/sqflite/issues/608.
    var id = entityId.uint8List;
    var where = IoWrapper.get.isAndroid ? "hex(id) = ?" : "id = ?";
    var whereArgs = [IoWrapper.get.isAndroid ? hex(id) : id];

    if (batch == null) {
      if (await delete(tableName, where: where, whereArgs: whereArgs)) {
        return true;
      } else {
        _log.e(
          "Failed to delete $tableName(${entityId.uuid.toString()})"
          " from database",
        );
        return false;
      }
    }

    batch.delete(tableName, where: where, whereArgs: whereArgs);
    return true;
  }

  Future<List<Map<String, dynamic>>> fetchAll(String tableName) async {
    return await query("SELECT * FROM $tableName");
  }
}
