import 'dart:io';

import 'package:adair_flutter_lib/managers/time_manager.dart';
import 'package:adair_flutter_lib/utils/date_time.dart';
import 'package:adair_flutter_lib/widgets/date_time_picker.dart';
import 'package:adair_flutter_lib/widgets/padded_checkbox.dart';
import 'package:collection/src/iterable_extensions.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/model/gen/anglers_log.pb.dart';
import 'package:mobile/pages/save_trip_page.dart';
import 'package:mobile/utils/protobuf_utils.dart';
import 'package:mobile/utils/trip_utils.dart';
import 'package:mobile/widgets/atmosphere_input.dart';
import 'package:mobile/widgets/tide_input.dart';
import 'package:mockito/mockito.dart';
import 'package:timezone/timezone.dart';

import '../../../../adair-flutter-lib/test/mocks/mocks.mocks.dart';
import '../../../../adair-flutter-lib/test/test_utils/finder.dart';
import '../../../../adair-flutter-lib/test/test_utils/testable.dart';
import '../../../../adair-flutter-lib/test/test_utils/widget.dart';
import '../mocks/mocks.mocks.dart';
import '../mocks/stubbed_managers.dart';
import '../test_utils.dart';

void main() {
  late StubbedManagers managers;

  late List<Catch> catches;
  late List<Angler> anglers;
  late List<BodyOfWater> bodiesOfWater;
  late List<GpsTrail> gpsTrails;
  late List<Species> species;
  late List<FishingSpot> fishingSpots;
  late List<Bait> baits;
  late List<WaterClarity> waterClarities;
  late Atmosphere atmosphere;

  Atmosphere defaultAtmosphere() {
    return Atmosphere(
      temperature: MultiMeasurement(
        system: MeasurementSystem.metric,
        mainValue: Measurement(unit: Unit.celsius, value: 15),
      ),
      skyConditions: [SkyCondition.cloudy],
      windSpeed: MultiMeasurement(
        system: MeasurementSystem.metric,
        mainValue: Measurement(unit: Unit.kilometers_per_hour, value: 6.5),
      ),
      windDirection: Direction.north,
      pressure: MultiMeasurement(
        system: MeasurementSystem.metric,
        mainValue: Measurement(unit: Unit.millibars, value: 1000),
      ),
      humidity: MultiMeasurement(
        mainValue: Measurement(unit: Unit.percent, value: 50),
      ),
      visibility: MultiMeasurement(
        system: MeasurementSystem.metric,
        mainValue: Measurement(unit: Unit.kilometers, value: 10),
      ),
      moonPhase: MoonPhase.full,
      sunriseTimestamp: Int64(1624348800000),
      sunsetTimestamp: Int64(1624381200000),
    );
  }

  List<Angler> defaultAnglers() {
    return [Angler(id: randomId(), name: "Me")];
  }

  List<Bait> defaultBaits() {
    var bait0Id = randomId();
    return [
      Bait(
        id: randomId(),
        name: "Worm",
        variants: [BaitVariant(id: bait0Id, baseId: bait0Id, color: "Red")],
      ),
    ];
  }

  List<BodyOfWater> defaultBodiesOfWater() {
    return [
      BodyOfWater(id: randomId(), name: "BOW 1"),
      BodyOfWater(id: randomId(), name: "BOW 2"),
      BodyOfWater(id: randomId(), name: "BOW 3"),
    ];
  }

  List<GpsTrail> defaultGpsTrails() {
    return [
      GpsTrail(id: randomId(), points: [GpsTrailPoint()]),
      GpsTrail(id: randomId(), points: [GpsTrailPoint(), GpsTrailPoint()]),
      GpsTrail(id: randomId(), points: [GpsTrailPoint()]),
    ];
  }

  List<Catch> defaultCatches() {
    return [
      Catch(
        id: randomId(),
        timestamp: Int64(dateTime(2020, 1, 1).millisecondsSinceEpoch),
        timeZone: TimeManager.get.currentTimeZone,
      ),
      Catch(
        id: randomId(),
        timestamp: Int64(dateTime(2020, 2, 1).millisecondsSinceEpoch),
        timeZone: TimeManager.get.currentTimeZone,
      ),
      Catch(
        id: randomId(),
        timestamp: Int64(dateTime(2020, 3, 1).millisecondsSinceEpoch),
        timeZone: TimeManager.get.currentTimeZone,
      ),
    ];
  }

  List<FishingSpot> defaultFishingSpots() {
    return [FishingSpot(id: randomId(), name: "Spot 1")];
  }

  List<Species> defaultSpecies() {
    return [Species(id: randomId(), name: "Rainbow Trout")];
  }

  List<WaterClarity> defaultWaterClarities() {
    return [WaterClarity(id: randomId(), name: "Clear")];
  }

  Trip defaultTrip() {
    return Trip(
      id: randomId(),
      startTimestamp: Int64(dateTime(2020, 1, 1, 9).millisecondsSinceEpoch),
      endTimestamp: Int64(dateTime(2020, 1, 3, 17).millisecondsSinceEpoch),
      timeZone: TimeManager.get.currentTimeZone,
      name: "Test Trip",
      catchIds: [catches[0].id, catches[2].id],
      bodyOfWaterIds: [bodiesOfWater[2].id],
      gpsTrailIds: [gpsTrails[0].id, gpsTrails[1].id],
      atmosphere: atmosphere,
      tide: Tide(
        type: TideType.incoming,
        timeZone: TimeManager.get.currentTimeZone,
      ),
      notes: "Test notes for a test trip.",
      waterClarityId: waterClarities[0].id,
      waterDepth: MultiMeasurement(
        system: MeasurementSystem.metric,
        mainValue: Measurement(unit: Unit.meters, value: 12),
      ),
      waterTemperature: MultiMeasurement(
        system: MeasurementSystem.metric,
        mainValue: Measurement(unit: Unit.celsius, value: 65),
      ),
      catchesPerSpecies: [
        Trip_CatchesPerEntity(entityId: species[0].id, value: 5),
      ],
      catchesPerFishingSpot: [
        Trip_CatchesPerEntity(entityId: fishingSpots[0].id, value: 10),
      ],
      catchesPerAngler: [
        Trip_CatchesPerEntity(entityId: anglers[0].id, value: 15),
      ],
      catchesPerBait: [
        Trip_CatchesPerBait(
          attachment: BaitAttachment(
            baitId: baits[0].id,
            variantId: baits[0].variants[0].id,
          ),
          value: 20,
        ),
      ],
    );
  }

  setUp(() {
    managers = StubbedManagers.create();

    catches = defaultCatches();
    atmosphere = defaultAtmosphere();
    anglers = defaultAnglers();
    bodiesOfWater = defaultBodiesOfWater();
    gpsTrails = defaultGpsTrails();
    species = defaultSpecies();
    fishingSpots = defaultFishingSpots();
    baits = defaultBaits();
    waterClarities = defaultWaterClarities();

    when(managers.anglerManager.entityExists(anglers[0].id)).thenReturn(true);
    when(managers.anglerManager.entity(anglers[0].id)).thenReturn(anglers[0]);
    when(
      managers.anglerManager.displayName(any, any),
    ).thenAnswer((invocation) => invocation.positionalArguments[1].name);

    when(managers.baitManager.variantFromAttachment(any)).thenAnswer((
      invocation,
    ) {
      var attachment = invocation.positionalArguments[0];
      var bait = baits.firstWhereOrNull((e) => e.id == attachment?.baitId);
      return bait?.variants.firstWhereOrNull(
        (e) => e.id == attachment.variantId,
      );
    });
    when(managers.baitManager.attachmentDisplayValue(any, any)).thenAnswer((
      invocation,
    ) {
      var attachment = invocation.positionalArguments[1];
      var bait = baits.firstWhereOrNull((e) => e.id == attachment?.baitId);
      var variant = bait?.variants.firstWhereOrNull(
        (e) => e.id == attachment.variantId,
      );
      if (bait == null && variant == null) {
        return "";
      } else if (bait == null) {
        return variant!.color;
      } else if (variant == null) {
        return bait.name;
      } else {
        return "${bait.name} (${variant.color})";
      }
    });

    when(managers.bodyOfWaterManager.list(any)).thenReturn(bodiesOfWater);
    when(
      managers.bodyOfWaterManager.displayName(any, any),
    ).thenAnswer((invocation) => invocation.positionalArguments[1].name);

    when(managers.gpsTrailManager.list(any)).thenReturn(gpsTrails);
    when(managers.gpsTrailManager.displayName(any, any)).thenAnswer(
      (invocation) =>
          "${invocation.positionalArguments[1].points.length} Points",
    );

    when(
      managers.catchManager.catches(
        any,
        filter: anyNamed("filter"),
        opt: anyNamed("opt"),
      ),
    ).thenReturn(catches);
    when(
      managers.catchManager.id(any),
    ).thenAnswer((invocation) => invocation.positionalArguments.first.id);
    when(managers.catchManager.list(any)).thenReturn(catches);
    when(managers.catchManager.displayName(any, any)).thenAnswer(
      (invocation) => formatTimestamp(
        invocation.positionalArguments[0],
        invocation.positionalArguments[1].timestamp.toInt(),
        null,
      ),
    );

    when(managers.customEntityManager.entityExists(any)).thenReturn(false);

    when(
      managers.fishingSpotManager.entityExists(fishingSpots[0].id),
    ).thenReturn(true);
    when(
      managers.fishingSpotManager.entity(fishingSpots[0].id),
    ).thenReturn(fishingSpots[0]);
    when(
      managers.fishingSpotManager.displayName(
        any,
        any,
        includeBodyOfWater: anyNamed("includeBodyOfWater"),
        includeLatLngLabels: anyNamed("includeLatLngLabels"),
      ),
    ).thenAnswer((invocation) => invocation.positionalArguments[1].name);

    when(managers.locationMonitor.currentLatLng).thenReturn(null);

    when(managers.speciesManager.entityExists(species[0].id)).thenReturn(true);
    when(managers.speciesManager.entity(species[0].id)).thenReturn(species[0]);
    when(
      managers.speciesManager.displayName(any, any),
    ).thenAnswer((invocation) => invocation.positionalArguments[1].name);
    stubFormatDisplayNamesFromIds(
      managers.speciesManager,
      (ids) => ids
          .where((id) => id == species[0].id)
          .map((_) => species[0].name)
          .toList(),
    );

    when(managers.waterClarityManager.entityExists(null)).thenReturn(false);
    when(
      managers.waterClarityManager.entityExists(waterClarities[0].id),
    ).thenReturn(true);
    when(
      managers.waterClarityManager.entity(waterClarities[0].id),
    ).thenReturn(waterClarities[0]);
    when(
      managers.waterClarityManager.displayName(any, any),
    ).thenAnswer((invocation) => invocation.positionalArguments[1].name);

    when(
      managers.tripManager.addOrUpdate(
        any,
        imageFiles: anyNamed("imageFiles"),
        setImages: true,
      ),
    ).thenAnswer((invocation) => Future.value(true));
    when(managers.tripManager.entityExists(any)).thenReturn(false);

    when(
      managers.userPreferenceManager.stream,
    ).thenAnswer((_) => const Stream.empty());
    when(managers.userPreferenceManager.tripFieldIds).thenReturn([]);
    when(
      managers.userPreferenceManager.airTemperatureSystem,
    ).thenReturn(MeasurementSystem.metric);
    when(
      managers.userPreferenceManager.airVisibilitySystem,
    ).thenReturn(MeasurementSystem.metric);
    when(
      managers.userPreferenceManager.airPressureSystem,
    ).thenReturn(MeasurementSystem.metric);
    when(
      managers.userPreferenceManager.airPressureImperialUnit,
    ).thenReturn(Unit.inch_of_mercury);
    when(
      managers.userPreferenceManager.windSpeedSystem,
    ).thenReturn(MeasurementSystem.metric);
    when(
      managers.userPreferenceManager.windSpeedMetricUnit,
    ).thenReturn(Unit.kilometers_per_hour);
    when(managers.userPreferenceManager.autoSetTripFields).thenReturn(true);
    when(managers.userPreferenceManager.autoAddCatchesToTrip).thenReturn(false);
    when(
      managers.userPreferenceManager.waterDepthSystem,
    ).thenReturn(MeasurementSystem.metric);
    when(
      managers.userPreferenceManager.waterTemperatureSystem,
    ).thenReturn(MeasurementSystem.metric);
    when(managers.userPreferenceManager.autoAddCatchesToTrip).thenReturn(false);
    when(
      managers.userPreferenceManager.catchListItemSubtitleFieldId,
    ).thenReturn(null);

    when(managers.lib.subscriptionManager.isFree).thenReturn(true);

    when(
      managers.lib.permissionHandlerWrapper.isLocationGranted,
    ).thenAnswer((_) => Future.value(true));

    managers.lib.stubCurrentTime(dateTime(2021, 2, 1, 10, 30));

    var timeZoneLocation = MockTimeZoneLocation();
    when(timeZoneLocation.displayNameUtc).thenReturn("America/New York");
    when(timeZoneLocation.name).thenReturn("America/New_York");
    when(
      managers.lib.timeManager.filteredLocations(
        any,
        exclude: anyNamed("exclude"),
      ),
    ).thenReturn([timeZoneLocation]);
  });

  testWidgets("Editing shows old values", (tester) async {
    var trip = defaultTrip();
    trip.imageNames.clear();
    trip.imageNames.addAll(["flutter_logo.png"]);

    await stubImage(managers, tester, "flutter_logo.png");

    await tester.pumpWidget(Testable((_) => SaveTripPage.edit(trip)));
    // Let image future settle.
    await tester.pumpAndSettle(const Duration(milliseconds: 250));

    expect(find.byType(Image), findsOneWidget);
    expect(find.text("Jan 1, 2020"), findsOneWidget);
    expect(find.text("9:00 AM"), findsOneWidget);
    expect(find.text("Jan 3, 2020"), findsOneWidget);
    expect(find.text("5:00 PM"), findsOneWidget);
    expect(find.text("America/New York"), findsOneWidget);
    expect(find.text("Test Trip"), findsOneWidget);
    expect(find.text("Test notes for a test trip."), findsOneWidget);
    expect(find.text("Clear"), findsOneWidget);
    expect(find.text("12"), findsOneWidget);
    expect(find.text("65"), findsOneWidget);
    expect(find.text("Cloudy"), findsOneWidget);
    expect(find.text("Incoming"), findsOneWidget);
    expect(find.text("Rainbow Trout"), findsOneWidget);
    expect(find.text("5"), findsOneWidget);
    expect(find.text("Spot 1"), findsOneWidget);
    expect(find.text("10"), findsOneWidget);
    expect(find.text("Me"), findsOneWidget);
    expect(find.text("15"), findsOneWidget);
    expect(find.text("Worm (Red)"), findsOneWidget);
    expect(find.text("20"), findsOneWidget);
    expect(find.text("Jan 1, 2020 at 12:00 AM"), findsOneWidget);
    expect(find.text("Mar 1, 2020 at 12:00 AM"), findsOneWidget);
    expect(find.text("BOW 3"), findsOneWidget);
    expect(find.text("1 Points"), findsOneWidget);
    expect(find.text("2 Points"), findsOneWidget);
  });

  testWidgets("Editing title", (tester) async {
    when(managers.tripManager.entityExists(any)).thenReturn(true);
    await tester.pumpWidget(Testable((_) => SaveTripPage.edit(defaultTrip())));
    expect(find.text("Edit Trip"), findsOneWidget);
    expect(find.text("New Trip"), findsNothing);
  });

  testWidgets("New title", (tester) async {
    await tester.pumpWidget(Testable((_) => const SaveTripPage()));
    expect(find.text("Edit Trip"), findsNothing);
    expect(find.text("New Trip"), findsOneWidget);
  });

  testWidgets("Atmosphere fetcher uses first catch fishing spot location", (
    tester,
  ) async {
    var catchId = randomId();
    var fishingSpotId = randomId();
    when(
      managers.catchManager.entity(catchId),
    ).thenReturn(Catch(id: catchId, fishingSpotId: fishingSpotId));
    when(
      managers.fishingSpotManager.entity(fishingSpotId),
    ).thenReturn(FishingSpot(id: fishingSpotId, lat: 3, lng: 4));

    await tester.pumpWidget(
      Testable(
        (_) => SaveTripPage.edit(Trip(id: randomId(), catchIds: [catchId])),
      ),
    );

    var fetcher = findFirst<AtmosphereInput>(tester).fetcher;
    expect(fetcher.latLng, isNotNull);
    expect(fetcher.latLng!.lat, 3);
    expect(fetcher.latLng!.lng, 4);
  });

  testWidgets("Atmosphere not auto-fetched for free users", (tester) async {
    when(managers.userPreferenceManager.tripFieldIds).thenReturn([
      tripFieldIdStartTimestamp,
      tripFieldIdEndTimestamp,
      tripFieldIdCatches,
      tripFieldIdAtmosphere,
    ]);

    var catches = [
      Catch(
        id: randomId(),
        timestamp: Int64(dateTime(2020, 1, 1, 5).millisecondsSinceEpoch),
      ),
    ];
    when(
      managers.catchManager.catches(
        any,
        filter: anyNamed("filter"),
        opt: anyNamed("opt"),
      ),
    ).thenReturn(catches);

    await tester.pumpWidget(Testable((_) => const SaveTripPage()));
    expect(find.text("Atmosphere and Weather"), findsOneWidget);

    when(managers.lib.subscriptionManager.isFree).thenReturn(true);

    // Select a catch to trigger auto updates.
    await tapAndSettle(tester, find.text("No catches"));
    await tapAndSettle(tester, find.byType(PaddedCheckbox).first);
    await tapAndSettle(tester, find.byType(BackButton));

    verify(managers.lib.subscriptionManager.isFree).called(1);
    verifyNever(managers.userPreferenceManager.autoFetchAtmosphere);
    verifyNever(managers.lib.httpWrapper.httpGet(any));
  });

  testWidgets("Atmosphere not auto-fetched if not tracked", (tester) async {
    when(managers.userPreferenceManager.tripFieldIds).thenReturn([
      tripFieldIdStartTimestamp,
      tripFieldIdEndTimestamp,
      tripFieldIdCatches,
    ]);

    var catches = [
      Catch(
        id: randomId(),
        timestamp: Int64(dateTime(2020, 1, 1, 5).millisecondsSinceEpoch),
      ),
    ];
    when(
      managers.catchManager.catches(
        any,
        filter: anyNamed("filter"),
        opt: anyNamed("opt"),
      ),
    ).thenReturn(catches);

    await tester.pumpWidget(Testable((_) => const SaveTripPage()));
    expect(find.text("Atmosphere and Weather"), findsNothing);

    when(managers.lib.subscriptionManager.isFree).thenReturn(false);

    // Select a catch to trigger auto updates.
    await tapAndSettle(tester, find.text("No catches"));
    await tapAndSettle(tester, find.byType(PaddedCheckbox).first);
    await tapAndSettle(tester, find.byType(BackButton));

    verify(managers.lib.subscriptionManager.isFree).called(1);
    verifyNever(managers.userPreferenceManager.autoFetchAtmosphere);
    verifyNever(managers.lib.httpWrapper.httpGet(any));
  });

  testWidgets("Atmosphere not auto-fetched if auto-fetch preference is false", (
    tester,
  ) async {
    when(managers.userPreferenceManager.tripFieldIds).thenReturn([
      tripFieldIdStartTimestamp,
      tripFieldIdEndTimestamp,
      tripFieldIdCatches,
      tripFieldIdAtmosphere,
    ]);

    var catches = [
      Catch(
        id: randomId(),
        timestamp: Int64(dateTime(2020, 1, 1, 5).millisecondsSinceEpoch),
      ),
    ];
    when(
      managers.catchManager.catches(
        any,
        filter: anyNamed("filter"),
        opt: anyNamed("opt"),
      ),
    ).thenReturn(catches);

    await tester.pumpWidget(Testable((_) => const SaveTripPage()));
    expect(find.text("Atmosphere and Weather"), findsOneWidget);

    when(managers.lib.subscriptionManager.isFree).thenReturn(false);
    when(managers.userPreferenceManager.autoFetchAtmosphere).thenReturn(false);

    // Select a catch to trigger auto updates.
    await tapAndSettle(tester, find.text("No catches"));
    await tapAndSettle(tester, find.byType(PaddedCheckbox).first);
    await tapAndSettle(tester, find.byType(BackButton));

    verify(managers.lib.subscriptionManager.isFree).called(1);
    verify(managers.userPreferenceManager.autoFetchAtmosphere).called(1);
    verifyNever(managers.lib.httpWrapper.httpGet(any));
  });

  testWidgets("Atmosphere not auto-fetched if trip field preference is false", (
    tester,
  ) async {
    when(managers.userPreferenceManager.tripFieldIds).thenReturn([
      tripFieldIdStartTimestamp,
      tripFieldIdEndTimestamp,
      tripFieldIdCatches,
      tripFieldIdAtmosphere,
    ]);

    var catches = [
      Catch(
        id: randomId(),
        timestamp: Int64(dateTime(2020, 1, 1, 5).millisecondsSinceEpoch),
      ),
    ];
    when(
      managers.catchManager.catches(
        any,
        filter: anyNamed("filter"),
        opt: anyNamed("opt"),
      ),
    ).thenReturn(catches);

    await tester.pumpWidget(Testable((_) => const SaveTripPage()));
    expect(find.text("Atmosphere and Weather"), findsOneWidget);

    when(managers.lib.subscriptionManager.isFree).thenReturn(false);
    when(managers.userPreferenceManager.autoFetchAtmosphere).thenReturn(true);
    when(managers.userPreferenceManager.autoSetTripFields).thenReturn(false);

    // Select a catch to trigger auto updates.
    await tapAndSettle(tester, find.text("No catches"));
    await tapAndSettle(tester, find.byType(PaddedCheckbox).first);
    await tapAndSettle(tester, find.byType(BackButton));

    verify(managers.lib.subscriptionManager.isFree).called(1);
    verify(managers.userPreferenceManager.autoFetchAtmosphere).called(1);

    // 3 calls when catches are picked, and 2 calls rendering the auto-fill
    // checkbox header.
    verify(managers.userPreferenceManager.autoSetTripFields).called(5);
    verifyNever(managers.lib.httpWrapper.httpGet(any));
  });

  testWidgets("Atmosphere is auto-fetched", (tester) async {
    when(
      managers.userPreferenceManager.stream,
    ).thenAnswer((_) => const Stream.empty());
    when(managers.userPreferenceManager.atmosphereFieldIds).thenReturn([]);
    when(managers.userPreferenceManager.tripFieldIds).thenReturn([
      tripFieldIdStartTimestamp,
      tripFieldIdEndTimestamp,
      tripFieldIdCatches,
      tripFieldIdAtmosphere,
    ]);

    var catches = [
      Catch(
        id: randomId(),
        timestamp: Int64(dateTime(2020, 1, 1, 5).millisecondsSinceEpoch),
      ),
    ];
    when(
      managers.catchManager.catches(
        any,
        filter: anyNamed("filter"),
        opt: anyNamed("opt"),
      ),
    ).thenReturn(catches);

    await tester.pumpWidget(Testable((_) => const SaveTripPage()));

    // Check AtmosphereInput data.
    await ensureVisibleAndSettle(tester, find.byType(AtmosphereInput));
    await tapAndSettle(tester, find.byType(AtmosphereInput));
    expect(find.text("Today at 10:30 AM"), findsOneWidget);
    await tapAndSettle(tester, find.byType(BackButton));

    when(managers.lib.subscriptionManager.isFree).thenReturn(false);
    when(managers.userPreferenceManager.autoFetchAtmosphere).thenReturn(true);
    when(managers.userPreferenceManager.autoSetTripFields).thenReturn(true);
    when(
      managers.locationMonitor.currentLatLng,
    ).thenReturn(LatLng(lat: 1, lng: 2));
    when(managers.propertiesManager.visualCrossingApiKey).thenReturn("");

    var response = MockResponse();
    when(response.statusCode).thenReturn(HttpStatus.ok);
    when(response.body).thenReturn("");
    when(
      managers.lib.httpWrapper.httpGet(any),
    ).thenAnswer((_) => Future.value(response));

    // Select a catch to trigger auto updates.
    await tapAndSettle(tester, find.text("No catches"));
    await tapAndSettle(tester, find.byType(PaddedCheckbox).first);
    await tapAndSettle(tester, find.byType(BackButton));

    // Verify we try to fetch.
    verify(managers.lib.httpWrapper.httpGet(any)).called(1);

    // Check AtmosphereInput data.
    await ensureVisibleAndSettle(tester, find.byType(AtmosphereInput));
    await tapAndSettle(tester, find.byType(AtmosphereInput));
    expect(find.text("Jan 1, 2020 at 5:00 AM"), findsOneWidget);
  });

  // Stubs everything needed to auto-fetch a tide when a catch is picked, and
  // returns the stubbed catch's timestamp in seconds.
  int stubTideAutoFetch({bool isFree = false, bool autoFetchTide = true}) {
    when(managers.userPreferenceManager.tripFieldIds).thenReturn([
      tripFieldIdStartTimestamp,
      tripFieldIdEndTimestamp,
      tripFieldIdCatches,
      tripFieldIdTide,
    ]);
    when(managers.lib.subscriptionManager.isFree).thenReturn(isFree);
    when(
      managers.userPreferenceManager.autoFetchTide,
    ).thenReturn(autoFetchTide);
    when(managers.userPreferenceManager.autoSetTripFields).thenReturn(true);
    when(managers.propertiesManager.worldTidesApiKey).thenReturn("");
    when(
      managers.userPreferenceManager.tideHeightSystem,
    ).thenReturn(MeasurementSystem.metric);
    when(
      managers.locationMonitor.currentLatLng,
    ).thenReturn(LatLng(lat: 1, lng: 2));

    var catches = [
      Catch(
        id: randomId(),
        timestamp: Int64(dateTime(2020, 1, 1, 5).millisecondsSinceEpoch),
      ),
    ];
    when(
      managers.catchManager.catches(
        any,
        filter: anyNamed("filter"),
        opt: anyNamed("opt"),
      ),
    ).thenReturn(catches);

    var seconds = dateTime(2020, 1, 1, 5).millisecondsSinceEpoch ~/ 1000;
    var json =
        '{"heights": ['
        '{"dt": ${seconds - 3600}, "height": 1.0},'
        '{"dt": $seconds, "height": 2.0},'
        '{"dt": ${seconds + 3600}, "height": 3.0}'
        '], "extremes": []}';
    when(
      managers.lib.httpWrapper.httpGet(any),
    ).thenAnswer((_) => Future.value(Response(json, HttpStatus.ok)));

    return seconds;
  }

  Future<void> pickFirstCatch(WidgetTester tester) async {
    await tapAndSettle(tester, find.text("No catches"));
    await tapAndSettle(tester, find.byType(PaddedCheckbox).first);
    await tapAndSettle(tester, find.byType(BackButton));
  }

  testWidgets("Tide is auto-fetched", (tester) async {
    stubTideAutoFetch();

    await tester.pumpWidget(Testable((_) => const SaveTripPage()));
    expect(findFirst<TideInput>(tester).controller.hasValue, isFalse);

    await pickFirstCatch(tester);

    var uri = verify(
      managers.lib.httpWrapper.httpGet(captureAny),
    ).captured.single;
    expect((uri as Uri).host, "worldtides.info");

    var tide = findFirst<TideInput>(tester).controller.value!;
    expect(tide.type, TideType.incoming);
    expect(tide.daysHeights.length, 3);
  });

  testWidgets("Tide not auto-fetched for free users", (tester) async {
    stubTideAutoFetch(isFree: true);

    await tester.pumpWidget(Testable((_) => const SaveTripPage()));
    await pickFirstCatch(tester);

    verifyNever(managers.lib.httpWrapper.httpGet(any));
    expect(findFirst<TideInput>(tester).controller.hasValue, isFalse);
  });

  testWidgets("Tide not auto-fetched if not tracked", (tester) async {
    stubTideAutoFetch();
    when(managers.userPreferenceManager.tripFieldIds).thenReturn([
      tripFieldIdStartTimestamp,
      tripFieldIdEndTimestamp,
      tripFieldIdCatches,
    ]);

    await tester.pumpWidget(Testable((_) => const SaveTripPage()));
    expect(find.byType(TideInput), findsNothing);

    await pickFirstCatch(tester);

    verifyNever(managers.lib.httpWrapper.httpGet(any));
  });

  testWidgets("Tide not auto-fetched if auto-fetch preference is false", (
    tester,
  ) async {
    stubTideAutoFetch(autoFetchTide: false);

    await tester.pumpWidget(Testable((_) => const SaveTripPage()));
    await pickFirstCatch(tester);

    verifyNever(managers.lib.httpWrapper.httpGet(any));
    expect(findFirst<TideInput>(tester).controller.hasValue, isFalse);
  });

  testWidgets("Tide not auto-fetched if auto-set trip fields is false", (
    tester,
  ) async {
    stubTideAutoFetch();
    when(managers.userPreferenceManager.autoSetTripFields).thenReturn(false);

    await tester.pumpWidget(Testable((_) => const SaveTripPage()));
    await pickFirstCatch(tester);

    verifyNever(managers.lib.httpWrapper.httpGet(any));
  });

  testWidgets("Tide fetcher uses first catch fishing spot location", (
    tester,
  ) async {
    when(managers.userPreferenceManager.tripFieldIds).thenReturn([
      tripFieldIdStartTimestamp,
      tripFieldIdEndTimestamp,
      tripFieldIdCatches,
      tripFieldIdTide,
    ]);

    var fishingSpotId = randomId();
    var catchId = randomId();
    when(
      managers.catchManager.entity(catchId),
    ).thenReturn(Catch(id: catchId, fishingSpotId: fishingSpotId));
    when(
      managers.fishingSpotManager.entity(fishingSpotId),
    ).thenReturn(FishingSpot(id: fishingSpotId, lat: 3, lng: 4));

    await tester.pumpWidget(
      Testable(
        (_) => SaveTripPage.edit(Trip(id: randomId(), catchIds: [catchId])),
      ),
    );

    var fishingSpot = findFirst<TideInput>(tester).fishingSpot;
    expect(fishingSpot, isNotNull);
    expect(fishingSpot!.lat, 3);
    expect(fishingSpot.lng, 4);
  });

  testWidgets("Saving sets tide and its time zone", (tester) async {
    stubTideAutoFetch();

    await tester.pumpWidget(Testable((_) => const SaveTripPage()));
    await pickFirstCatch(tester);

    await ensureVisibleAndSettle(tester, find.text("SAVE"));
    await tapAndSettle(tester, find.text("SAVE"));

    var result = verify(
      managers.tripManager.addOrUpdate(
        captureAny,
        imageFiles: anyNamed("imageFiles"),
        setImages: true,
      ),
    );
    result.called(1);

    var newTrip = result.captured.first as Trip;
    expect(newTrip.hasTide(), isTrue);
    expect(newTrip.tide.type, TideType.incoming);
    expect(newTrip.tide.timeZone, newTrip.timeZone);
  });

  testWidgets("Saving edits updates existing trip", (tester) async {
    var trip = defaultTrip();

    await tester.pumpWidget(Testable((_) => SaveTripPage.edit(trip)));

    await tapAndSettle(tester, find.text("SAVE"));

    var result = verify(
      managers.tripManager.addOrUpdate(
        captureAny,
        imageFiles: anyNamed("imageFiles"),
        setImages: true,
      ),
    );
    result.called(1);

    var newTrip = result.captured.first as Trip;
    expect(newTrip, isNotNull);
    expect(newTrip, trip);
  });

  testWidgets("Saving empty trip doesn't set protobuf fields", (tester) async {
    await tester.pumpWidget(Testable((_) => const SaveTripPage()));

    await tapAndSettle(tester, find.text("SAVE"));

    var result = verify(
      managers.tripManager.addOrUpdate(
        captureAny,
        imageFiles: anyNamed("imageFiles"),
        setImages: true,
      ),
    );
    result.called(1);

    var newTrip = result.captured.first as Trip;
    expect(newTrip, isNotNull);
    expect(newTrip.hasId(), isTrue);
    expect(newTrip.hasStartTimestamp(), isTrue);
    expect(newTrip.hasEndTimestamp(), isTrue);
    expect(newTrip.hasTimeZone(), isTrue);
    expect(newTrip.catchIds, isEmpty);
    expect(newTrip.bodyOfWaterIds, isEmpty);
    expect(newTrip.gpsTrailIds, isEmpty);
    expect(newTrip.catchesPerSpecies, isEmpty);
    expect(newTrip.catchesPerAngler, isEmpty);
    expect(newTrip.catchesPerFishingSpot, isEmpty);
    expect(newTrip.catchesPerBait, isEmpty);
    expect(newTrip.customEntityValues, isEmpty);
    expect(newTrip.hasName(), isFalse);
    expect(newTrip.hasAtmosphere(), isFalse);
    expect(newTrip.hasTide(), isFalse);
    expect(newTrip.hasNotes(), isFalse);
    expect(newTrip.hasWaterClarityId(), isFalse);
    expect(newTrip.hasWaterDepth(), isFalse);
    expect(newTrip.hasWaterTemperature(), isFalse);
  });

  testWidgets("All Day checkboxes are checked on initial build", (
    tester,
  ) async {
    var trip = defaultTrip()
      ..startTimestamp = Int64(dateTime(2020, 1, 1).millisecondsSinceEpoch)
      ..endTimestamp = Int64(dateTime(2020, 1, 1).millisecondsSinceEpoch);

    await tester.pumpWidget(Testable((_) => SaveTripPage.edit(trip)));

    // Verify time pickers are disabled.
    var timePickers = tester.widgetList<TimePicker>(find.byType(TimePicker));
    expect(timePickers.length, 2);
    expect(timePickers.first.enabled, isFalse);
    expect(timePickers.last.enabled, isFalse);

    // Verify "All Day" checkboxes are checked.
    var checkboxes = tester
        .widgetList<PaddedCheckbox>(find.byType(PaddedCheckbox))
        .toList();

    // First two checkboxes are for auto-set/auto-add fields.
    expect(checkboxes.length, 4);
    expect(checkboxes[2].isChecked, isTrue);
    expect(checkboxes[3].isChecked, isTrue);
  });

  testWidgets("Checking All Day sets time of day to 0", (tester) async {
    var trip = defaultTrip();

    await tester.pumpWidget(Testable((_) => SaveTripPage.edit(trip)));

    await tapAndSettle(tester, find.byType(PaddedCheckbox).at(2));
    await tapAndSettle(tester, find.byType(PaddedCheckbox).at(3));
    await tapAndSettle(tester, find.text("SAVE"));

    var result = verify(
      managers.tripManager.addOrUpdate(
        captureAny,
        imageFiles: anyNamed("imageFiles"),
        setImages: true,
      ),
    );
    result.called(1);

    var newTrip = result.captured.first as Trip;
    expect(newTrip, isNotNull);

    var startTimestamp = dateTimestamp(newTrip.startTimestamp.toInt());
    expect(startTimestamp.hour, 0);
    expect(startTimestamp.minute, 0);

    var endTimestamp = dateTimestamp(newTrip.endTimestamp.toInt());
    expect(endTimestamp.hour, 0);
    expect(endTimestamp.minute, 0);
  });

  testWidgets("Per entity not automatically updated if not showing", (
    tester,
  ) async {
    when(managers.userPreferenceManager.tripFieldIds).thenReturn([
      Id(uuid: "0f012ca1-aae3-4aec-86e2-d85479eb6d66"), // Start
      Id(uuid: "c6afa4ff-add6-4a01-b69a-ba6f9b456c85"), // End
      Id(uuid: "d9a83fa6-926d-474d-8ddf-8d0e044d2ea4"), // Name
      Id(uuid: "0806fcc4-5d77-44b4-85e2-ebc066f37e12"), // Catches
    ]);

    var catches = [
      Catch(
        id: randomId(),
        timestamp: Int64(dateTime(2020, 1, 1, 5).millisecondsSinceEpoch),
        anglerId: randomId(),
        fishingSpotId: randomId(),
        speciesIds: [randomId()],
        baits: [BaitAttachment(baitId: randomId())],
      ),
    ];
    when(
      managers.catchManager.catches(
        any,
        filter: anyNamed("filter"),
        opt: anyNamed("opt"),
      ),
    ).thenReturn(catches);

    await tester.pumpWidget(Testable((_) => const SaveTripPage()));

    // Select a catch to trigger auto updates.
    await tapAndSettle(tester, find.text("No catches"));
    await tapAndSettle(tester, find.byType(PaddedCheckbox).first);
    await tapAndSettle(tester, find.byType(BackButton));

    // Save changes, and verify per entities aren't set.
    await tapAndSettle(tester, find.text("SAVE"));

    var result = verify(
      managers.tripManager.addOrUpdate(
        captureAny,
        imageFiles: anyNamed("imageFiles"),
        setImages: true,
      ),
    );
    result.called(1);

    var trip = result.captured.first as Trip;
    expect(trip.catchesPerAngler.isEmpty, isTrue);
    expect(trip.catchesPerFishingSpot.isEmpty, isTrue);
    expect(trip.catchesPerSpecies.isEmpty, isTrue);
    expect(trip.catchesPerBait.isEmpty, isTrue);
  });

  testWidgets("Per entity not automatically updated if auto-set is off", (
    tester,
  ) async {
    when(managers.anglerManager.entityExists(any)).thenReturn(true);
    when(managers.anglerManager.entity(any)).thenReturn(Angler(id: randomId()));
    when(managers.anglerManager.displayName(any, any)).thenReturn("Me");

    when(managers.baitManager.entityExists(any)).thenReturn(true);
    when(managers.baitManager.entity(any)).thenReturn(Bait(id: randomId()));
    when(managers.baitManager.displayName(any, any)).thenReturn("Bait");

    when(managers.fishingSpotManager.entityExists(any)).thenReturn(true);
    when(
      managers.fishingSpotManager.entity(any),
    ).thenReturn(FishingSpot(id: randomId()));
    when(
      managers.fishingSpotManager.displayName(
        any,
        any,
        useLatLngFallback: anyNamed("useLatLngFallback"),
        includeBodyOfWater: anyNamed("includeBodyOfWater"),
      ),
    ).thenReturn("Spot");

    when(managers.speciesManager.entityExists(any)).thenReturn(true);
    when(
      managers.speciesManager.entity(any),
    ).thenReturn(Species(id: randomId()));
    when(managers.speciesManager.displayName(any, any)).thenReturn("Species");
    stubFormatDisplayNamesFromIds(managers.speciesManager, (_) => ["Species"]);

    // Empty result shows all fields.
    when(managers.userPreferenceManager.tripFieldIds).thenReturn([]);
    when(managers.userPreferenceManager.autoSetTripFields).thenReturn(false);

    var catches = [
      Catch(
        id: randomId(),
        timestamp: Int64(dateTime(2020, 1, 1, 5).millisecondsSinceEpoch),
        anglerId: randomId(),
        fishingSpotId: randomId(),
        speciesIds: [randomId()],
        baits: [BaitAttachment(baitId: randomId())],
      ),
    ];
    when(
      managers.catchManager.catches(
        any,
        filter: anyNamed("filter"),
        opt: anyNamed("opt"),
      ),
    ).thenReturn(catches);

    await tester.pumpWidget(Testable((_) => const SaveTripPage()));

    // Select a catch to trigger auto updates.
    await tapAndSettle(tester, find.text("No catches"));
    await tapAndSettle(tester, find.byType(PaddedCheckbox).first);
    await tapAndSettle(tester, find.byType(BackButton));

    // Save changes, and verify per entities are set.
    await tapAndSettle(tester, find.text("SAVE"));

    var result = verify(
      managers.tripManager.addOrUpdate(
        captureAny,
        imageFiles: anyNamed("imageFiles"),
        setImages: true,
      ),
    );
    result.called(1);

    var trip = result.captured.first as Trip;
    expect(trip.catchesPerAngler.isEmpty, isTrue);
    expect(trip.catchesPerFishingSpot.isEmpty, isTrue);
    expect(trip.catchesPerSpecies.isEmpty, isTrue);
    expect(trip.catchesPerBait.isEmpty, isTrue);
  });

  testWidgets("Per entity updated when catches are picked", (tester) async {
    when(managers.anglerManager.entityExists(any)).thenReturn(true);
    when(managers.anglerManager.entity(any)).thenReturn(Angler(id: randomId()));
    when(managers.anglerManager.displayName(any, any)).thenReturn("Me");

    when(managers.baitManager.entityExists(any)).thenReturn(true);
    when(managers.baitManager.entity(any)).thenReturn(Bait(id: randomId()));
    when(managers.baitManager.displayName(any, any)).thenReturn("Bait");

    when(managers.fishingSpotManager.entityExists(any)).thenReturn(true);
    when(
      managers.fishingSpotManager.entity(any),
    ).thenReturn(FishingSpot(id: randomId()));
    when(
      managers.fishingSpotManager.displayName(
        any,
        any,
        useLatLngFallback: anyNamed("useLatLngFallback"),
        includeBodyOfWater: anyNamed("includeBodyOfWater"),
      ),
    ).thenReturn("Spot");

    when(managers.speciesManager.entityExists(any)).thenReturn(true);
    when(
      managers.speciesManager.entity(any),
    ).thenReturn(Species(id: randomId()));
    when(managers.speciesManager.displayName(any, any)).thenReturn("Species");
    stubFormatDisplayNamesFromIds(managers.speciesManager, (_) => ["Species"]);

    // Empty result shows all fields.
    when(managers.userPreferenceManager.tripFieldIds).thenReturn([]);

    var catches = [
      Catch(
        id: randomId(),
        timestamp: Int64(dateTime(2020, 1, 1, 5).millisecondsSinceEpoch),
        anglerId: randomId(),
        fishingSpotId: randomId(),
        speciesIds: [randomId()],
        baits: [BaitAttachment(baitId: randomId())],
      ),
    ];
    when(
      managers.catchManager.catches(
        any,
        filter: anyNamed("filter"),
        opt: anyNamed("opt"),
      ),
    ).thenReturn(catches);

    await tester.pumpWidget(Testable((_) => const SaveTripPage()));

    // Select a catch to trigger auto updates.
    await tapAndSettle(tester, find.text("No catches"));
    await tapAndSettle(tester, find.byType(PaddedCheckbox).first);
    await tapAndSettle(tester, find.byType(BackButton));

    // Save changes, and verify per entities are set.
    await tapAndSettle(tester, find.text("SAVE"));

    var result = verify(
      managers.tripManager.addOrUpdate(
        captureAny,
        imageFiles: anyNamed("imageFiles"),
        setImages: true,
      ),
    );
    result.called(1);

    var trip = result.captured.first as Trip;
    expect(trip.catchesPerAngler.isNotEmpty, isTrue);
    expect(trip.catchesPerFishingSpot.isNotEmpty, isTrue);
    expect(trip.catchesPerSpecies.isNotEmpty, isTrue);
    expect(trip.catchesPerBait.isNotEmpty, isTrue);
  });

  testWidgets("Bodies of water not updated on picked if not showing", (
    tester,
  ) async {
    when(
      managers.fishingSpotManager.entity(any),
    ).thenReturn(FishingSpot(id: randomId(), bodyOfWaterId: randomId()));
    when(
      managers.fishingSpotManager.displayName(
        any,
        any,
        useLatLngFallback: anyNamed("useLatLngFallback"),
        includeBodyOfWater: anyNamed("includeBodyOfWater"),
      ),
    ).thenReturn("Spot");

    when(managers.userPreferenceManager.tripFieldIds).thenReturn([
      Id(uuid: "0f012ca1-aae3-4aec-86e2-d85479eb6d66"), // Start
      Id(uuid: "c6afa4ff-add6-4a01-b69a-ba6f9b456c85"), // End
      Id(uuid: "d9a83fa6-926d-474d-8ddf-8d0e044d2ea4"), // Name
      Id(uuid: "0806fcc4-5d77-44b4-85e2-ebc066f37e12"), // Catches
    ]);

    var catches = [
      Catch(
        id: randomId(),
        timestamp: Int64(dateTime(2020, 1, 1, 5).millisecondsSinceEpoch),
        anglerId: randomId(),
        fishingSpotId: randomId(),
        speciesIds: [randomId()],
        baits: [BaitAttachment(baitId: randomId())],
      ),
    ];
    when(
      managers.catchManager.catches(
        any,
        filter: anyNamed("filter"),
        opt: anyNamed("opt"),
      ),
    ).thenReturn(catches);

    await tester.pumpWidget(Testable((_) => const SaveTripPage()));

    // Select a catch to trigger auto updates.
    await tapAndSettle(tester, find.text("No catches"));
    await tapAndSettle(tester, find.byType(PaddedCheckbox).first);
    await tapAndSettle(tester, find.byType(BackButton));

    // Save changes, and verify per species aren't set.
    await tapAndSettle(tester, find.text("SAVE"));

    var result = verify(
      managers.tripManager.addOrUpdate(
        captureAny,
        imageFiles: anyNamed("imageFiles"),
        setImages: true,
      ),
    );
    result.called(1);

    var trip = result.captured.first as Trip;
    expect(trip.bodyOfWaterIds.isEmpty, isTrue);
  });

  testWidgets("Bodies of water updated on picked", (tester) async {
    var id1 = randomId();
    var id2 = randomId();
    var invalidBowId = Id(uuid: "");
    var validBowId = randomId();

    when(managers.fishingSpotManager.entityExists(any)).thenReturn(true);
    when(
      managers.fishingSpotManager.entity(id1),
    ).thenReturn(FishingSpot(id: randomId(), bodyOfWaterId: invalidBowId));
    when(
      managers.fishingSpotManager.entity(id2),
    ).thenReturn(FishingSpot(id: randomId(), bodyOfWaterId: validBowId));
    when(
      managers.fishingSpotManager.displayName(
        any,
        any,
        useLatLngFallback: anyNamed("useLatLngFallback"),
        includeBodyOfWater: anyNamed("includeBodyOfWater"),
      ),
    ).thenReturn("Spot");

    // Empty result shows all fields.
    when(managers.userPreferenceManager.tripFieldIds).thenReturn([]);

    var catches = [
      Catch(id: randomId(), fishingSpotId: id1),
      Catch(id: randomId(), fishingSpotId: id2),
    ];
    when(
      managers.catchManager.catches(
        any,
        filter: anyNamed("filter"),
        opt: anyNamed("opt"),
      ),
    ).thenReturn(catches);

    await tester.pumpWidget(Testable((_) => const SaveTripPage()));

    // Select a catch to trigger auto updates.
    await tapAndSettle(tester, find.text("No catches"));
    await tapAndSettle(tester, find.byType(PaddedCheckbox).first);
    await tapAndSettle(tester, find.byType(BackButton));

    // Save changes, and verify per species aren't set.
    await tapAndSettle(tester, find.text("SAVE"));

    var result = verify(
      managers.tripManager.addOrUpdate(
        captureAny,
        imageFiles: anyNamed("imageFiles"),
        setImages: true,
      ),
    );
    result.called(1);

    var trip = result.captured.first as Trip;
    expect(trip.bodyOfWaterIds.length, 1);
  });

  testWidgets("Calculated bodies of water doesn't update when empty", (
    tester,
  ) async {
    var id1 = randomId();
    var id2 = randomId();
    var invalidBowId1 = Id(uuid: "");
    var invalidBowId2 = Id(uuid: "");

    when(managers.fishingSpotManager.entityExists(any)).thenReturn(true);
    when(
      managers.fishingSpotManager.entity(id1),
    ).thenReturn(FishingSpot(id: randomId(), bodyOfWaterId: invalidBowId1));
    when(
      managers.fishingSpotManager.entity(id2),
    ).thenReturn(FishingSpot(id: randomId(), bodyOfWaterId: invalidBowId2));
    when(
      managers.fishingSpotManager.displayName(
        any,
        any,
        useLatLngFallback: anyNamed("useLatLngFallback"),
        includeBodyOfWater: anyNamed("includeBodyOfWater"),
      ),
    ).thenReturn("Spot");

    // Empty result shows all fields.
    when(managers.userPreferenceManager.tripFieldIds).thenReturn([]);

    var catches = [
      Catch(id: randomId(), fishingSpotId: id1),
      Catch(id: randomId(), fishingSpotId: id2),
    ];
    when(
      managers.catchManager.catches(
        any,
        filter: anyNamed("filter"),
        opt: anyNamed("opt"),
      ),
    ).thenReturn(catches);

    await tester.pumpWidget(Testable((_) => const SaveTripPage()));

    // Select a catch to trigger auto updates.
    await tapAndSettle(tester, find.text("No catches"));
    await tapAndSettle(tester, find.byType(PaddedCheckbox).first);
    await tapAndSettle(tester, find.byType(BackButton));

    // Save changes, and verify per species aren't set.
    await tapAndSettle(tester, find.text("SAVE"));

    var result = verify(
      managers.tripManager.addOrUpdate(
        captureAny,
        imageFiles: anyNamed("imageFiles"),
        setImages: true,
      ),
    );
    result.called(1);

    var trip = result.captured.first as Trip;
    expect(trip.bodyOfWaterIds.isEmpty, isTrue);
  });

  testWidgets("Catch images not updated on picked if not showing", (
    tester,
  ) async {
    when(managers.userPreferenceManager.tripFieldIds).thenReturn([
      Id(uuid: "0f012ca1-aae3-4aec-86e2-d85479eb6d66"), // Start
      Id(uuid: "c6afa4ff-add6-4a01-b69a-ba6f9b456c85"), // End
      Id(uuid: "d9a83fa6-926d-474d-8ddf-8d0e044d2ea4"), // Name
      Id(uuid: "0806fcc4-5d77-44b4-85e2-ebc066f37e12"), // Catches
    ]);

    await stubImages(managers, tester, [
      "flutter_logo.png",
      "anglers_log_logo.png",
      "android_logo.png",
    ]);

    // Setup catches and editing trip to have the same photo so we can verify
    // duplicate photos are displayed, nor added to the trip.
    var trip = defaultTrip()
      ..catchIds.clear()
      ..imageNames.add("flutter_logo.png");

    var catches = [
      Catch(
        id: randomId(),
        timestamp: Int64(dateTime(2020, 1, 1, 5).millisecondsSinceEpoch),
        imageNames: [
          "flutter_logo.png",
          "anglers_log_logo.png",
          "android_logo.png",
        ],
      ),
    ];
    when(
      managers.catchManager.catches(
        any,
        filter: anyNamed("filter"),
        opt: anyNamed("opt"),
      ),
    ).thenReturn(catches);

    await tester.pumpWidget(Testable((_) => SaveTripPage.edit(trip)));
    await tester.pumpAndSettle(const Duration(milliseconds: 50));

    // We aren't tracking images, nothing should be shown.
    expect(find.byType(Image), findsNothing);

    await tapAndSettle(tester, find.text("No catches"));
    await tapAndSettle(tester, find.byType(PaddedCheckbox).first);
    await tapAndSettle(tester, find.byType(BackButton));
    await tester.pumpAndSettle(const Duration(milliseconds: 50));

    // The two new photos should not be shown since we aren't tracking photos.
    expect(find.byType(Image), findsNothing);

    await tapAndSettle(tester, find.text("SAVE"));

    var result = verify(
      managers.tripManager.addOrUpdate(
        any,
        imageFiles: captureAnyNamed("imageFiles"),
        setImages: true,
      ),
    );
    result.called(1);

    var images = result.captured.first as List<File>;
    expect(images.isEmpty, isTrue);
  });

  testWidgets("Catch images updated on picked", (tester) async {
    await stubImages(managers, tester, [
      "flutter_logo.png",
      "anglers_log_logo.png",
      "android_logo.png",
    ]);

    // Setup catches and editing trip to have the same photo so we can verify
    // duplicate photos are displayed, nor added to the trip.
    var trip = defaultTrip()
      ..catchIds.clear()
      ..imageNames.add("flutter_logo.png");

    var catches = [
      Catch(
        id: randomId(),
        timestamp: Int64(dateTime(2020, 1, 1, 5).millisecondsSinceEpoch),
        imageNames: [
          "anglers_log_logo.png",
          "android_logo.png",
          "android_logo.png", // Duplicate should not show in the UI.
        ],
      ),
    ];
    when(
      managers.catchManager.catches(
        any,
        filter: anyNamed("filter"),
        opt: anyNamed("opt"),
      ),
    ).thenReturn(catches);

    await tester.pumpWidget(Testable((_) => SaveTripPage.edit(trip)));
    await tester.pumpAndSettle(const Duration(milliseconds: 50));

    // Until catches are selected, only old trip photos are shown.
    expect(find.byType(Image), findsOneWidget);

    await tapAndSettle(tester, find.text("No catches"));
    await tapAndSettle(tester, find.byType(PaddedCheckbox).first);
    await tapAndSettle(tester, find.byType(BackButton));
    await tester.pumpAndSettle(const Duration(milliseconds: 50));

    // The two new photos should be shown. The one duplicate should not.
    expect(find.byType(Image), findsNWidgets(3));

    await tapAndSettle(tester, find.text("SAVE"));

    var result = verify(
      managers.tripManager.addOrUpdate(
        any,
        imageFiles: captureAnyNamed("imageFiles"),
        setImages: true,
      ),
    );
    result.called(1);

    var images = result.captured.first as List<File>;
    expect(images.length, 3);
  });

  testWidgets("Time is updated when catches are picked", (tester) async {
    managers.lib.stubCurrentTime(dateTime(2020, 1, 1, 3, 30));

    var catches = [
      Catch(
        id: randomId(),
        timestamp: Int64(dateTime(2020, 1, 1, 5).millisecondsSinceEpoch),
        timeZone: TimeManager.get.currentTimeZone,
      ),
      Catch(
        id: randomId(),
        timestamp: Int64(dateTime(2020, 2, 1, 8).millisecondsSinceEpoch),
        timeZone: TimeManager.get.currentTimeZone,
      ),
      Catch(
        id: randomId(),
        timestamp: Int64(dateTime(2020, 3, 1, 15).millisecondsSinceEpoch),
        timeZone: TimeManager.get.currentTimeZone,
      ),
    ];
    when(
      managers.catchManager.catches(
        any,
        filter: anyNamed("filter"),
        opt: anyNamed("opt"),
      ),
    ).thenReturn(catches);
    when(
      managers.catchManager.id(any),
    ).thenAnswer((invocation) => invocation.positionalArguments.first.id);

    await tester.pumpWidget(Testable((_) => const SaveTripPage()));

    expect(find.text("Jan 1, 2020"), findsNWidgets(2));
    expect(find.text("3:30 AM"), findsNWidgets(2));

    await ensureVisibleAndSettle(tester, find.text("No catches"));
    await tapAndSettle(tester, find.text("No catches"));
    await tapAndSettle(tester, findManageableListItemCheckbox(tester, "All"));
    await tapAndSettle(tester, find.byType(BackButton));

    expect(find.text("Jan 1, 2020"), findsOneWidget);
    expect(find.text("Mar 1, 2020"), findsOneWidget);
    expect(find.text("5:00 AM"), findsOneWidget);
    expect(find.text("3:00 PM"), findsOneWidget);
  });

  testWidgets("Time is not updated when auto-set is off", (tester) async {
    managers.lib.stubCurrentTime(dateTime(2020, 1, 1, 3, 30));

    var catches = [
      Catch(
        id: randomId(),
        timestamp: Int64(dateTime(2020, 1, 1, 5).millisecondsSinceEpoch),
        timeZone: TimeManager.get.currentTimeZone,
      ),
      Catch(
        id: randomId(),
        timestamp: Int64(dateTime(2020, 2, 1, 8).millisecondsSinceEpoch),
        timeZone: TimeManager.get.currentTimeZone,
      ),
      Catch(
        id: randomId(),
        timestamp: Int64(dateTime(2020, 3, 1, 15).millisecondsSinceEpoch),
        timeZone: TimeManager.get.currentTimeZone,
      ),
    ];
    when(
      managers.catchManager.catches(
        any,
        filter: anyNamed("filter"),
        opt: anyNamed("opt"),
      ),
    ).thenReturn(catches);
    when(
      managers.catchManager.id(any),
    ).thenAnswer((invocation) => invocation.positionalArguments.first.id);

    when(managers.userPreferenceManager.autoSetTripFields).thenReturn(false);

    await tester.pumpWidget(Testable((_) => const SaveTripPage()));

    expect(find.text("Jan 1, 2020"), findsNWidgets(2));
    expect(find.text("3:30 AM"), findsNWidgets(2));

    await ensureVisibleAndSettle(tester, find.text("No catches"));
    await tapAndSettle(tester, find.text("No catches"));
    await tapAndSettle(tester, findManageableListItemCheckbox(tester, "All"));
    await tapAndSettle(tester, find.byType(BackButton));

    expect(find.text("Jan 1, 2020"), findsNWidgets(2));
    expect(find.text("3:30 AM"), findsNWidgets(2));
  });

  testWidgets("Time is not updated if catches picked is empty", (tester) async {
    managers.lib.stubCurrentTime(dateTime(2020, 1, 1, 3, 30));

    var catches = [
      Catch(
        id: randomId(),
        timestamp: Int64(dateTime(2020, 1, 1, 5).millisecondsSinceEpoch),
      ),
      Catch(
        id: randomId(),
        timestamp: Int64(dateTime(2020, 2, 1, 8).millisecondsSinceEpoch),
      ),
      Catch(
        id: randomId(),
        timestamp: Int64(dateTime(2020, 3, 1, 15).millisecondsSinceEpoch),
      ),
    ];
    when(
      managers.catchManager.catches(any, filter: anyNamed("filter")),
    ).thenReturn(catches);
    when(
      managers.catchManager.id(any),
    ).thenAnswer((invocation) => invocation.positionalArguments.first.id);

    await tester.pumpWidget(Testable((_) => const SaveTripPage()));

    expect(find.text("Jan 1, 2020"), findsNWidgets(2));
    expect(find.text("3:30 AM"), findsNWidgets(2));

    await ensureVisibleAndSettle(tester, find.text("No catches"));
    await tapAndSettle(tester, find.text("No catches"));
    await tapAndSettle(tester, find.byType(BackButton));

    expect(find.text("Jan 1, 2020"), findsNWidgets(2));
    expect(find.text("3:30 AM"), findsNWidgets(2));
  });

  testWidgets("Time is not updated if picked catches no longer exist", (
    tester,
  ) async {
    managers.lib.stubCurrentTime(dateTime(2020, 1, 1, 3, 30));

    when(
      managers.catchManager.id(any),
    ).thenAnswer((invocation) => invocation.positionalArguments.first.id);

    await pumpContext(tester, (_) => const SaveTripPage());
    await tester.pumpAndSettle();

    expect(find.text("Jan 1, 2020"), findsNWidgets(2));
    expect(find.text("3:30 AM"), findsNWidgets(2));

    await ensureVisibleAndSettle(tester, find.text("No catches"));
    await tapAndSettle(tester, find.text("No catches"));
    await tapAndSettle(tester, find.byType(PaddedCheckbox).first);

    // Simulate the picked catches being deleted before picking finishes.
    when(
      managers.catchManager.catches(
        any,
        filter: anyNamed("filter"),
        opt: anyNamed("opt"),
      ),
    ).thenReturn([]);
    await tapAndSettle(tester, find.byType(BackButton));

    expect(tester.takeException(), isNull);
    expect(find.text("Jan 1, 2020"), findsNWidgets(2));
    expect(find.text("3:30 AM"), findsNWidgets(2));
  });

  testWidgets(
    "Only date is updated when catches picked and all-day is checked",
    (tester) async {
      managers.lib.stubCurrentTime(dateTime(2020, 1, 1, 3, 30));

      var catches = [
        Catch(
          id: randomId(),
          timestamp: Int64(dateTime(2020, 1, 1, 5).millisecondsSinceEpoch),
        ),
        Catch(
          id: randomId(),
          timestamp: Int64(dateTime(2020, 2, 1, 8).millisecondsSinceEpoch),
        ),
        Catch(
          id: randomId(),
          timestamp: Int64(dateTime(2020, 3, 1, 15).millisecondsSinceEpoch),
        ),
      ];
      when(
        managers.catchManager.catches(
          any,
          filter: anyNamed("filter"),
          opt: anyNamed("opt"),
        ),
      ).thenReturn(catches);
      when(
        managers.catchManager.id(any),
      ).thenAnswer((invocation) => invocation.positionalArguments.first.id);

      await tester.pumpWidget(Testable((_) => const SaveTripPage()));

      expect(find.text("Jan 1, 2020"), findsNWidgets(2));
      expect(find.text("3:30 AM"), findsNWidgets(2));

      await tapAndSettle(tester, find.byType(Checkbox).at(2));
      await tapAndSettle(tester, find.byType(Checkbox).at(3));

      expect(find.text("12:00 AM"), findsNWidgets(2));

      await ensureVisibleAndSettle(tester, find.text("No catches"));
      await tapAndSettle(tester, find.text("No catches"));
      await tapAndSettle(tester, findManageableListItemCheckbox(tester, "All"));
      await tapAndSettle(tester, find.byType(BackButton));

      expect(find.text("Jan 1, 2020"), findsOneWidget);
      expect(find.text("Mar 1, 2020"), findsOneWidget);
      expect(find.text("5:00 AM"), findsNothing);
      expect(find.text("3:00 PM"), findsNothing);
      expect(find.text("12:00 AM"), findsNWidgets(2));
    },
  );

  testWidgets("Timestamps show if tracked IDs are empty", (tester) async {
    when(managers.userPreferenceManager.tripFieldIds).thenReturn([]);
    managers.lib.stubCurrentTime(dateTime(2020, 1, 1, 3, 30));

    await tester.pumpWidget(Testable((_) => const SaveTripPage()));

    expect(find.text("Jan 1, 2020"), findsNWidgets(2));
    expect(find.text("3:30 AM"), findsNWidgets(2));
  });

  testWidgets("Editing trip without start/end time defaults to current time", (
    tester,
  ) async {
    var now = dateTime(2020, 1, 1, 3, 30);
    managers.lib.stubCurrentTime(now);

    await tester.pumpWidget(
      Testable((_) => SaveTripPage.edit(Trip(id: randomId()))),
    );

    await tapAndSettle(tester, find.text("SAVE"));

    var result = verify(
      managers.tripManager.addOrUpdate(
        captureAny,
        imageFiles: anyNamed("imageFiles"),
        setImages: true,
      ),
    );
    result.called(1);

    var trip = result.captured.first as Trip;
    expect(trip.startTimestamp.toInt(), now.millisecondsSinceEpoch);
    expect(trip.endTimestamp.toInt(), now.millisecondsSinceEpoch);
  });

  testWidgets("Saving with auto-add prompts and includes matching catches", (
    tester,
  ) async {
    when(managers.userPreferenceManager.autoAddCatchesToTrip).thenReturn(true);

    // catches[0] has timestamp dateTime(2020, 1, 1) which falls within
    // the trip range. catches[1] and catches[2] are outside the range.
    var trip = Trip(
      id: randomId(),
      startTimestamp: Int64(dateTime(2019, 12, 31).millisecondsSinceEpoch),
      endTimestamp: Int64(dateTime(2020, 1, 2).millisecondsSinceEpoch),
      timeZone: TimeManager.get.currentTimeZone,
    );

    await tester.pumpWidget(Testable((_) => SaveTripPage.edit(trip)));
    await tapAndSettle(tester, find.text("SAVE"));

    // Verify the auto-add prompt is shown.
    expect(
      find.text(
        "1 catch was made during this trip that hasn't yet been added. Add it now?",
      ),
      findsOneWidget,
    );

    // Confirm the prompt.
    await tapAndSettle(tester, find.text("YES"));

    var result = verify(
      managers.tripManager.addOrUpdate(
        captureAny,
        imageFiles: anyNamed("imageFiles"),
        setImages: true,
      ),
    );
    result.called(1);

    var savedTrip = result.captured.first as Trip;
    expect(savedTrip.catchIds, contains(catches[0].id));
  });

  testWidgets("Saving with auto-add sets fields from auto-added catches", (
    tester,
  ) async {
    when(managers.userPreferenceManager.autoAddCatchesToTrip).thenReturn(true);

    when(managers.anglerManager.entityExists(any)).thenReturn(true);
    when(managers.anglerManager.entity(any)).thenReturn(Angler(id: randomId()));
    when(managers.anglerManager.displayName(any, any)).thenReturn("Me");

    when(managers.baitManager.entityExists(any)).thenReturn(true);
    when(managers.baitManager.entity(any)).thenReturn(Bait(id: randomId()));
    when(managers.baitManager.displayName(any, any)).thenReturn("Bait");

    when(managers.fishingSpotManager.entityExists(any)).thenReturn(true);
    when(
      managers.fishingSpotManager.entity(any),
    ).thenReturn(FishingSpot(id: randomId()));
    when(
      managers.fishingSpotManager.displayName(
        any,
        any,
        useLatLngFallback: anyNamed("useLatLngFallback"),
        includeBodyOfWater: anyNamed("includeBodyOfWater"),
      ),
    ).thenReturn("Spot");

    when(managers.speciesManager.entityExists(any)).thenReturn(true);
    when(
      managers.speciesManager.entity(any),
    ).thenReturn(Species(id: randomId()));
    when(managers.speciesManager.displayName(any, any)).thenReturn("Species");

    // Falls within the trip's date range set below, and isn't already
    // selected, so it will be offered for auto-add.
    var autoAddedCatch = Catch(
      id: randomId(),
      timestamp: Int64(dateTime(2020, 1, 1, 5).millisecondsSinceEpoch),
      anglerId: anglers[0].id,
      fishingSpotId: fishingSpots[0].id,
      speciesIds: [species[0].id],
      baits: [BaitAttachment(baitId: baits[0].id)],
    );
    when(managers.catchManager.list(any)).thenReturn([autoAddedCatch]);
    when(
      managers.catchManager.catches(
        any,
        filter: anyNamed("filter"),
        opt: anyNamed("opt"),
      ),
    ).thenReturn([autoAddedCatch]);

    var trip = Trip(
      id: randomId(),
      startTimestamp: Int64(dateTime(2019, 12, 31).millisecondsSinceEpoch),
      endTimestamp: Int64(dateTime(2020, 1, 2).millisecondsSinceEpoch),
      timeZone: TimeManager.get.currentTimeZone,
    );

    await tester.pumpWidget(Testable((_) => SaveTripPage.edit(trip)));
    await tapAndSettle(tester, find.text("SAVE"));

    // Confirm the auto-add prompt.
    await tapAndSettle(tester, find.text("YES"));

    var result = verify(
      managers.tripManager.addOrUpdate(
        captureAny,
        imageFiles: anyNamed("imageFiles"),
        setImages: true,
      ),
    );
    result.called(1);

    var savedTrip = result.captured.first as Trip;
    expect(savedTrip.catchIds, contains(autoAddedCatch.id));
    expect(savedTrip.catchesPerAngler, isNotEmpty);
    expect(savedTrip.catchesPerFishingSpot, isNotEmpty);
    expect(savedTrip.catchesPerSpecies, isNotEmpty);
    expect(savedTrip.catchesPerBait, isNotEmpty);
  });

  Future<Trip> saveAndCapture(WidgetTester tester) async {
    await tapAndSettle(tester, find.text("SAVE"));
    return verify(
          managers.tripManager.addOrUpdate(
            captureAny,
            imageFiles: anyNamed("imageFiles"),
            setImages: true,
          ),
        ).captured.single
        as Trip;
  }

  Future<void> pickDay(WidgetTester tester, String label, String day) async {
    await ensureVisibleAndSettle(tester, find.text(label));
    await tapAndSettle(tester, find.text(label));
    await tapAndSettle(tester, find.text(day).last);
    await tapAndSettle(tester, find.text("OK"));
  }

  Future<void> pickChicago(WidgetTester tester) async {
    when(
      managers.lib.timeManager.filteredLocations(
        any,
        exclude: anyNamed("exclude"),
      ),
    ).thenReturn([TimeZoneLocation.fromName("America/Chicago")]);
    await ensureVisibleAndSettle(tester, find.text("America/New York"));
    await tapAndSettle(tester, find.text("America/New York"));
    await tapAndSettle(tester, find.substring("America/Chicago"));
  }

  int chicagoTimestamp(int day, int hour) => TZDateTime(
    getLocation("America/Chicago"),
    2020,
    1,
    day,
    hour,
  ).millisecondsSinceEpoch;

  testWidgets("Changing start date and time saves them", (tester) async {
    var trip = defaultTrip();
    await pumpContext(tester, (_) => SaveTripPage.edit(trip));

    await pickDay(tester, "Start Date", "2");
    await tapAndSettle(tester, find.text("Start Time"));
    await pickTimeAndSettle(
      tester,
      oldHour: "9",
      oldMinute: "00",
      newHour: "8",
      newMinute: "15",
    );
    expect(find.text("Jan 2, 2020"), findsOneWidget);
    expect(find.text("8:15 AM"), findsOneWidget);

    var newTrip = await saveAndCapture(tester);
    expect(
      newTrip.startTimestamp.toInt(),
      dateTime(2020, 1, 2, 8, 15).millisecondsSinceEpoch,
    );
    expect(newTrip.endTimestamp, trip.endTimestamp);
  });

  testWidgets("Changing end date and time saves them", (tester) async {
    // Cleared so its "5" isn't mistaken for the time picker's hour.
    var trip = defaultTrip()..catchesPerSpecies.clear();
    await pumpContext(tester, (_) => SaveTripPage.edit(trip));

    await pickDay(tester, "End Date", "4");
    await tapAndSettle(tester, find.text("End Time"));
    await pickTimeAndSettle(
      tester,
      oldHour: "5",
      oldMinute: "00",
      newHour: "6",
      newMinute: "45",
      am: false,
    );
    expect(find.text("Jan 4, 2020"), findsOneWidget);
    expect(find.text("6:45 PM"), findsOneWidget);

    var newTrip = await saveAndCapture(tester);
    expect(newTrip.startTimestamp, trip.startTimestamp);
    expect(
      newTrip.endTimestamp.toInt(),
      dateTime(2020, 1, 4, 18, 45).millisecondsSinceEpoch,
    );
  });

  testWidgets("Changing time zone keeps the displayed times", (tester) async {
    await pumpContext(tester, (_) => SaveTripPage.edit(defaultTrip()));

    await pickChicago(tester);

    var newTrip = await saveAndCapture(tester);
    expect(newTrip.timeZone, "America/Chicago");
    expect(newTrip.startTimestamp.toInt(), chicagoTimestamp(1, 9));
    expect(newTrip.endTimestamp.toInt(), chicagoTimestamp(3, 17));
  });

  testWidgets("Changing dates keeps the picked time zone", (tester) async {
    await pumpContext(tester, (_) => SaveTripPage.edit(defaultTrip()));

    await pickChicago(tester);
    await pickDay(tester, "Start Date", "2");
    await pickDay(tester, "End Date", "4");

    var newTrip = await saveAndCapture(tester);
    expect(newTrip.timeZone, "America/Chicago");
    expect(newTrip.startTimestamp.toInt(), chicagoTimestamp(2, 9));
    expect(newTrip.endTimestamp.toInt(), chicagoTimestamp(4, 17));
  });
}
