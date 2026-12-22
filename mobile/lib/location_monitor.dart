import 'dart:async';

import 'package:adair_flutter_lib/managers/permissions_manager.dart';
import 'package:adair_flutter_lib/utils/log.dart';
import 'package:adair_flutter_lib/wrappers/io_wrapper.dart';
import 'package:adair_flutter_lib/wrappers/permission_handler_wrapper.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/model/gen/anglers_log.pb.dart';
import 'package:quiver/strings.dart';

import 'utils/protobuf_utils.dart';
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
  final _controller = StreamController<LatLng>.broadcast();

  StreamSubscription<Position>? _positionUpdateSub;
  LatLng? _lastKnownLocation;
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
      _onLocationChanged(_latLngFromPosition(pos));
    }

    _updatePositionStream();
    _initialized = true;
  }

  Stream<LatLng> get stream => _controller.stream;

  /// The device's last known coordinates, without a heading. See
  /// [currentLocation].
  LatLng? get currentLatLng {
    var loc = _lastKnownLocation;
    return loc == null ? null : LatLng(lat: loc.lat, lng: loc.lng);
  }

  /// The device's last known coordinates and heading.
  LatLng? get currentLocation => _lastKnownLocation;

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
          (pos) => _onLocationChanged(_latLngFromPosition(pos)),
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

  LatLng _latLngFromPosition(Position pos) {
    return LatLng(lat: pos.latitude, lng: pos.longitude, heading: pos.heading);
  }

  void _onLocationChanged(LatLng loc) {
    if (!loc.isValid) {
      _log.w("Location ($loc) not valid, nothing to do...");
      return;
    }

    _log.d("Received location update $loc");
    _lastKnownLocation = loc;
    _controller.add(_lastKnownLocation!);
  }
}
