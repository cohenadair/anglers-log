import 'dart:convert';

import 'package:adair_flutter_lib/managers/preference_manager.dart';
import 'package:flutter/foundation.dart';

import 'local_database_manager.dart';
import 'model/gen/anglers_log.pb.dart';
import 'utils/protobuf_utils.dart';

/// A [PreferenceManager] that stores values in the app's database, so they're
/// included in backups.
abstract class DatabasePreferenceManager extends PreferenceManager {
  static const _keyId = "id";
  static const _keyValue = "value";

  @protected
  String get tableName;

  @override
  @protected
  Future<Map<String, dynamic>> load() async => {
    for (final row in await LocalDatabaseManager.get.fetchAll(tableName))
      row[_keyId]!: jsonDecode(row[_keyValue]),
  };

  @override
  @protected
  Future<void> save(String key, dynamic value) => LocalDatabaseManager.get
      .insertOrReplace(tableName, {_keyId: key, _keyValue: jsonEncode(value)});

  @override
  @protected
  Future<void> delete(String key) => LocalDatabaseManager.get.delete(
    tableName,
    where: "$_keyId = ?",
    whereArgs: [key],
  );

  @protected
  Future<void> putId(String key, Id? value) => put(key, value?.uuid.toString());

  @protected
  Id? id(String key) {
    if (!preferences.containsKey(key)) {
      return null;
    }
    return safeParseId(preferences[key]);
  }

  @protected
  Future<void> putIdCollection(String key, Iterable<Id>? value) {
    if (setEquals(idList(key).toSet(), value?.toSet())) {
      return Future.value();
    }

    return put(key, value?.map((id) => id.uuid.toString()).toList());
  }

  @protected
  List<Id> idList(String key) {
    return stringList(key).map(parseId).toList();
  }

  @protected
  Map<Id, T> idMap<T>(String key) {
    if (!preferences.containsKey(key)) {
      return {};
    }

    return (preferences[key] as Map<String, dynamic>).map(
      (k, v) => MapEntry(Id(uuid: k), v),
    );
  }

  @protected
  Future<void> putIdMap<T>(String key, Map<Id, T>? value) {
    if (mapEquals<Id, T>(idMap(key), value)) {
      return Future.value();
    }

    return put(key, value?.map((key, value) => MapEntry(key.uuid, value)));
  }
}
