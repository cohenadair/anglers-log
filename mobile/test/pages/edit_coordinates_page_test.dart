import 'dart:async';

import 'package:adair_flutter_lib/widgets/animated_visibility.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/map/map_type.dart';
import 'package:mobile/map/mapbox_map_controller.dart';
import 'package:mobile/model/gen/anglers_log.pb.dart';
import 'package:mobile/pages/edit_coordinates_page.dart';
import 'package:mobile/res/gen/custom_icons.dart';
import 'package:mobile/utils/protobuf_utils.dart';
import 'package:mobile/widgets/input_controller.dart';
import 'package:mockito/mockito.dart';

import '../../../../adair-flutter-lib/test/test_utils/finder.dart';
import '../mocks/stubbed_managers.dart';
import '../mocks/stubbed_map_controller.dart';
import '../test_utils.dart';

void main() {
  late StubbedManagers managers;
  late StubbedMapController mapController;

  setUp(() {
    managers = StubbedManagers.create();
    mapController = StubbedMapController(managers);

    when(managers.userPreferenceManager.mapType).thenReturn(MapType.light.id);
    when(managers.propertiesManager.mapboxApiKey).thenReturn("KEY");
    when(managers.lib.ioWrapper.isAndroid).thenReturn(false);
  });

  testWidgets("Controller defaults to 0, 0", (tester) async {
    when(managers.locationMonitor.currentLatLng).thenReturn(null);

    var spotController = InputController<FishingSpot>();
    await pumpMap(tester, mapController, EditCoordinatesPage(spotController));

    expect(spotController.value!.lat.toStringAsFixed(4), "0.0000");
    expect(spotController.value!.lng.toStringAsFixed(4), "0.0000");
    expect(find.text("Lat: 0.000000, Lng: 0.000000"), findsOneWidget);
  });

  testWidgets("Controller has value", (tester) async {
    var spotController = InputController<FishingSpot>();
    spotController.value = FishingSpot(lat: 1.234567, lng: 7.654321);
    await pumpMap(tester, mapController, EditCoordinatesPage(spotController));

    expect(find.text("Lat: 1.234567, Lng: 7.654321"), findsOneWidget);
  });

  testWidgets("Symbol is created on startup", (tester) async {
    var spotController = InputController<FishingSpot>();
    spotController.value = FishingSpot(lat: 1.234567, lng: 7.654321);
    await pumpMap(tester, mapController, EditCoordinatesPage(spotController));

    expect(mapController.value.symbols.length, 1);
  });

  testWidgets(
    "Symbol stays unset if the map was disposed while it was being added",
    (tester) async {
      when(
        mapController.map.pointAnnotationManager.createMulti(any),
      ).thenThrow(MissingPluginException());

      var spotController = InputController<FishingSpot>();
      spotController.value = FishingSpot(lat: 1.234567, lng: 7.654321);
      await pumpMap(tester, mapController, EditCoordinatesPage(spotController));

      expect(mapController.value.symbols, isEmpty);
    },
  );

  testWidgets("Target shows while map is moving", (tester) async {
    var spotController = InputController<FishingSpot>();
    spotController.value = FishingSpot(lat: 1.234567, lng: 7.654321);

    mapController.stubCameraPosition(
      CameraPosition(latLng: spotController.value!.latLng),
    );
    await pumpMap(tester, mapController, EditCoordinatesPage(spotController));

    // Verify target isn't showing.
    expect(
      findFirstWithIcon<AnimatedVisibility>(
        tester,
        CustomIcons.mapTarget,
      ).isVisible,
      isFalse,
    );

    // Manually invoke controller update listener to trigger _updateTarget.
    mapController.moveMap(isMoving: true);
    await tester.pumpAndSettle(const Duration(milliseconds: 50));

    // Verify target is showing.
    expect(
      findFirstWithIcon<AnimatedVisibility>(
        tester,
        CustomIcons.mapTarget,
      ).isVisible,
      isTrue,
    );

    // Verify target is still showing after the gesture ends, since the map can
    // still be gliding.
    mapController.moveMap(isMoving: false);
    await tester.pumpAndSettle(const Duration(milliseconds: 50));
    expect(
      findFirstWithIcon<AnimatedVisibility>(
        tester,
        CustomIcons.mapTarget,
      ).isVisible,
      isTrue,
    );

    mapController.idle(tester);
    await tester.pumpAndSettle(const Duration(milliseconds: 50));

    // Verify target isn't showing.
    expect(
      findFirstWithIcon<AnimatedVisibility>(
        tester,
        CustomIcons.mapTarget,
      ).isVisible,
      isFalse,
    );
  });

  testWidgets("Controller is updated when the gesture ends", (tester) async {
    var spotController = InputController<FishingSpot>();
    spotController.value = FishingSpot(lat: 1.234567, lng: 7.654321);
    await pumpMap(tester, mapController, EditCoordinatesPage(spotController));

    mapController.stubCameraPosition(
      CameraPosition(latLng: LatLng(lat: 2.3456, lng: 6.5432)),
    );

    // Manually invoke onMapMoveCallback.
    mapController.moveMap(isMoving: false);
    await tester.pumpAndSettle(const Duration(milliseconds: 50));

    expect(spotController.value!.lat.toStringAsFixed(4), "2.3456");
    expect(spotController.value!.lng.toStringAsFixed(4), "6.5432");
    expect(find.text("Lat: 2.345600, Lng: 6.543200"), findsOneWidget);
  });

  testWidgets("Pin moves to the new position after a drag", (tester) async {
    var spotController = InputController<FishingSpot>();
    spotController.value = FishingSpot(lat: 1.234567, lng: 7.654321);
    await pumpMap(tester, mapController, EditCoordinatesPage(spotController));

    mapController.moveMap(isMoving: true);
    mapController.stubCameraPosition(
      CameraPosition(latLng: LatLng(lat: 2.3456, lng: 6.5432)),
    );
    mapController.moveMap(isMoving: false);
    mapController.idle(tester);
    await tester.pumpAndSettle(const Duration(milliseconds: 50));

    final pin = mapController.value.symbols.single;
    expect(pin.latLng.lat, 2.3456);
    expect(pin.latLng.lng, 6.5432);
  });

  testWidgets("Coordinates don't change if the map was disposed", (
    tester,
  ) async {
    var spotController = InputController<FishingSpot>();
    spotController.value = FishingSpot(lat: 1.234567, lng: 7.654321);
    await pumpMap(tester, mapController, EditCoordinatesPage(spotController));

    when(
      mapController.map.value.getCameraState(),
    ).thenThrow(MissingPluginException());
    mapController.moveMap(isMoving: false);
    await tester.pumpAndSettle(const Duration(milliseconds: 50));

    expect(spotController.value!.lat, 1.234567);
    expect(spotController.value!.lng, 7.654321);
  });

  testWidgets("Coordinates don't change when idle without a drag", (
    tester,
  ) async {
    var spotController = InputController<FishingSpot>();
    spotController.value = FishingSpot(lat: 1.234567, lng: 7.654321);
    await pumpMap(tester, mapController, EditCoordinatesPage(spotController));

    mapController.stubCameraPosition(
      CameraPosition(latLng: LatLng(lat: 2.3456, lng: 6.5432)),
    );
    mapController.idle(tester);
    await tester.pumpAndSettle(const Duration(milliseconds: 50));

    expect(spotController.value!.lat, 1.234567);
    expect(spotController.value!.lng, 7.654321);
  });

  testWidgets("Pin and coordinates match where the map stops gliding", (
    tester,
  ) async {
    var spotController = InputController<FishingSpot>();
    spotController.value = FishingSpot(lat: 1.234567, lng: 7.654321);
    await pumpMap(tester, mapController, EditCoordinatesPage(spotController));

    mapController.moveMap(isMoving: true);
    mapController.stubCameraPosition(
      CameraPosition(latLng: LatLng(lat: 2.3456, lng: 6.5432)),
    );
    mapController.moveMap(isMoving: false);
    await tester.pumpAndSettle(const Duration(milliseconds: 50));

    // The map keeps gliding after the gesture ends.
    mapController.stubCameraPosition(
      CameraPosition(latLng: LatLng(lat: 3.4567, lng: 5.4321)),
    );
    mapController.idle(tester);
    await tester.pumpAndSettle(const Duration(milliseconds: 50));

    expect(spotController.value!.lat, 3.4567);
    expect(spotController.value!.lng, 5.4321);
    expect(find.text("Lat: 3.456700, Lng: 5.432100"), findsOneWidget);
    expect(mapController.value.symbols.single.latLng.lat, 3.4567);
    expect(mapController.value.symbols.single.latLng.lng, 5.4321);
  });

  testWidgets("Pin doesn't move until the map stops gliding", (tester) async {
    var spotController = InputController<FishingSpot>();
    spotController.value = FishingSpot(lat: 1.234567, lng: 7.654321);
    await pumpMap(tester, mapController, EditCoordinatesPage(spotController));

    mapController.moveMap(isMoving: true);
    mapController.stubCameraPosition(
      CameraPosition(latLng: LatLng(lat: 2.3456, lng: 6.5432)),
    );
    mapController.moveMap(isMoving: false);
    await tester.pumpAndSettle(const Duration(milliseconds: 50));

    expect(mapController.value.symbols.single.latLng.lat, 1.234567);
    expect(mapController.value.symbols.single.latLng.lng, 7.654321);
  });

  testWidgets("Nothing changes when idle during a gesture", (tester) async {
    var spotController = InputController<FishingSpot>();
    spotController.value = FishingSpot(lat: 1.234567, lng: 7.654321);
    await pumpMap(tester, mapController, EditCoordinatesPage(spotController));

    mapController.stubCameraPosition(
      CameraPosition(latLng: LatLng(lat: 2.3456, lng: 6.5432)),
    );
    mapController.moveMap(isMoving: true);
    mapController.idle(tester);
    await tester.pumpAndSettle(const Duration(milliseconds: 50));

    expect(spotController.value!.lat, 1.234567);
    expect(
      findFirstWithIcon<AnimatedVisibility>(
        tester,
        CustomIcons.mapTarget,
      ).isVisible,
      isTrue,
    );
  });

  testWidgets("Closing the page while reading the position doesn't crash", (
    tester,
  ) async {
    var spotController = InputController<FishingSpot>();
    spotController.value = FishingSpot(lat: 1.234567, lng: 7.654321);
    await pumpMap(tester, mapController, EditCoordinatesPage(spotController));

    final camera = Completer<CameraState>();
    when(
      mapController.map.value.getCameraState(),
    ).thenAnswer((_) => camera.future);
    mapController.moveMap(isMoving: false);

    await tester.pumpWidget(const SizedBox());
    camera.complete(
      CameraState(
        center: LatLng(lat: 2.3456, lng: 6.5432).point,
        padding: MbxEdgeInsets(left: 0, right: 0, top: 0, bottom: 0),
        zoom: 0,
        bearing: 0,
        pitch: 0,
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
