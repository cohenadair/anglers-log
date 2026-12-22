import 'package:googleapis/drive/v3.dart';
import 'package:http/http.dart';
import 'package:material_ui/material_ui.dart';

class DriveApiWrapper {
  static var _instance = DriveApiWrapper._();

  static DriveApiWrapper get get => _instance;

  @visibleForTesting
  static void set(DriveApiWrapper wrapper) => _instance = wrapper;

  @visibleForTesting
  static void reset() => _instance = DriveApiWrapper._();

  DriveApiWrapper._();

  DriveApi newInstance(Client client) => DriveApi(client);
}
