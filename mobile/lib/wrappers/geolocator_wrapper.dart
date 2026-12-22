import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';

class GeolocatorWrapper {
  static var _instance = GeolocatorWrapper._();

  static GeolocatorWrapper get get => _instance;

  @visibleForTesting
  static void set(GeolocatorWrapper wrapper) => _instance = wrapper;

  @visibleForTesting
  static void reset() => _instance = GeolocatorWrapper._();

  GeolocatorWrapper._();

  Future<Position?> getLastKnownPosition() => Geolocator.getLastKnownPosition();

  Stream<Position> getPositionStream({LocationSettings? locationSettings}) =>
      Geolocator.getPositionStream(locationSettings: locationSettings);
}
