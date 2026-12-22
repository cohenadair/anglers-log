import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class ServicesWrapper {
  static var _instance = ServicesWrapper._();

  static ServicesWrapper get get => _instance;

  @visibleForTesting
  static void set(ServicesWrapper wrapper) => _instance = wrapper;

  @visibleForTesting
  static void reset() => _instance = ServicesWrapper._();

  ServicesWrapper._();

  MethodChannel methodChannel(String name) => MethodChannel(name);
}
