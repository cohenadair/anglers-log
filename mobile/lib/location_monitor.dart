import 'dart:async';

import 'package:adair_flutter_lib/managers/permissions_manager.dart';
import 'package:adair_flutter_lib/utils/log.dart';
import 'package:adair_flutter_lib/wrappers/io_wrapper.dart';
import 'package:adair_flutter_lib/wrappers/permission_handler_wrapper.dart';
import 'package:fixnum/fixnum.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/model/gen/anglers_log.pb.dart';
import 'package:quiver/strings.dart';

import 'wrappers/geolocator_wrapper.dart';

class LocationMonitor {
  static var _instance = LocationMonitor._();

  static LocationMonitor get get => _instance;

  @visibleForTesting
  static void set(LocationMonitor monitor) => _instance = monitor;

  @visibleForTesting
  static void reset() => _instance = LocationMonitor._();

  LocationMonitor._();

  final _log = const Log("LocationMonitor");
  final _distanceFilterMeters = 10;
  final _controller = StreamController<LocationPoint>.broadcast();

  StreamSubscription<Position>? _positionUpdateSub;
  LocationPoint? _lastKnownLocation;
  bool _initialized = false;

  GeolocatorWrapper get _geolocatorWrapper => GeolocatorWrapper.get;

  Future<void> initialize() async {
    if (_initialized ||
        (!(await PermissionHandlerWrapper.get.isLocationAlwaysGranted) &&
            !(await PermissionHandlerWrapper.get.isLocationGranted))) {
      return;
    }

    // The last known position is only a head start; the position stream
    // below provides updates either way. Some devices fail to read it (e.g.
    // ERROR_WHILE_ACQUIRING_POSITION on Android), which shouldn't stop app
    // initialization.
    Position? pos;
    try {
      pos = await _geolocatorWrapper.getLastKnownPosition();
    } catch (e) {
      _log.w("Failed to get last known position: $e");
    }
    if (pos != null) {
      _onLocationChanged(LocationPoint.fromPosition(pos));
    }

    _updatePositionStream();
    _initialized = true;
  }

  Stream<LocationPoint> get stream => _controller.stream;

  LatLng? get currentLatLng => _lastKnownLocation?.latLng;

  LocationPoint? get currentLocation => _lastKnownLocation;

  void _updatePositionStream([String? notificationDescription]) {
    bool isBackgroundMode = isNotEmpty(notificationDescription);

    LocationSettings? settings;
    if (IoWrapper.get.isIOS) {
      settings = AppleSettings(
        distanceFilter: _distanceFilterMeters,
        showBackgroundLocationIndicator: isBackgroundMode,
        allowBackgroundLocationUpdates: isBackgroundMode,
        pauseLocationUpdatesAutomatically: !isBackgroundMode,
      );
    } else if (IoWrapper.get.isAndroid) {
      ForegroundNotificationConfig? foregroundConfig;
      if (isBackgroundMode) {
        // TODO: Set notification icon color
        //  https://github.com/Baseflow/flutter-geolocator/issues/1277
        foregroundConfig = ForegroundNotificationConfig(
          notificationTitle: notificationDescription!,
          notificationText: "",
        );
      }

      settings = AndroidSettings(
        distanceFilter: _distanceFilterMeters,
        foregroundNotificationConfig: foregroundConfig,
      );
    } else {
      _log.w("Unsupported OS");
    }

    _positionUpdateSub?.cancel();
    _positionUpdateSub = _geolocatorWrapper
        .getPositionStream(locationSettings: settings)
        .listen(
          (pos) => _onLocationChanged(LocationPoint.fromPosition(pos)),
          onError: (e) => _log.w(
            "Device location disabled or insufficient permission for updates",
          ),
        );
  }

  Future<void> enableBackgroundMode(String notificationDescription) async {
    if (IoWrapper.get.isAndroid) {
      // TODO: Should probably show an explanation of why we need permission
      //  here (i.e. re-use NotificationPermissionPage).
      await PermissionsManager.get.requestNotification();
    }
    _updatePositionStream(notificationDescription);
  }

  void disableBackgroundMode() => _updatePositionStream();

  void _onLocationChanged(LocationPoint loc) {
    if (!loc.isValid) {
      _log.w("Location ($loc) not valid, nothing to do...");
      return;
    }

    _log.d("Received location update $loc");
    _lastKnownLocation = loc;
    _controller.add(_lastKnownLocation!);
  }
}

// TODO: Should be replaced with LatLng by adding a "heading" field.
class LocationPoint {
  static LocationPoint fromPosition(Position pos) {
    return LocationPoint(
      lat: pos.latitude,
      lng: pos.longitude,
      heading: pos.heading,
    );
  }

  double lat;
  double lng;
  double? heading;

  LocationPoint({required this.lat, required this.lng, required this.heading});

  LocationPoint.invalid() : lat = 0, lng = 0, heading = null;

  LatLng get latLng => LatLng(lat: lat, lng: lng);

  bool get isValid => lat != 0 && lng != 0;

  GpsTrailPoint toGpsTrailPoint(int timestamp) {
    return GpsTrailPoint(
      timestamp: Int64(timestamp),
      lat: lat,
      lng: lng,
      heading: heading,
    );
  }

  @override
  String toString() => "{lat=$lat, lng=$lng, heading=$heading}";
}
