import 'dart:io';

import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/managers/time_manager.dart';
import 'package:adair_flutter_lib/utils/date_range.dart';
import 'package:adair_flutter_lib/utils/log.dart';
import 'package:adair_flutter_lib/utils/string.dart';
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/angler_manager.dart';
import 'package:mobile/bait_manager.dart';
import 'package:mobile/catch_manager.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:quiver/strings.dart';

import 'custom_entity_manager.dart';
import 'fishing_spot_manager.dart';
import 'image_manager.dart';
import 'model/gen/anglers_log.pb.dart';
import 'named_entity_manager.dart';
import 'species_manager.dart';
import 'utils/catch_utils.dart';
import 'utils/protobuf_utils.dart';
import 'water_clarity_manager.dart';

class TripManager extends NamedEntityManager<Trip> {
  static var _instance = TripManager._();

  static TripManager get get => _instance;

  @visibleForTesting
  static void set(TripManager manager) => _instance = manager;

  @visibleForTesting
  static void reset() => _instance = TripManager._();

  TripManager._();

  final _log = const Log("TripManager");

  AnglerManager get _anglerManager => AnglerManager.get;

  BaitManager get _baitManager => BaitManager.get;

  CustomEntityManager get _customEntityManager => CustomEntityManager.get;

  FishingSpotManager get _fishingSpotManager => FishingSpotManager.get;

  ImageManager get _imageManager => ImageManager.get;

  SpeciesManager get _speciesManager => SpeciesManager.get;

  WaterClarityManager get _waterClarityManager => WaterClarityManager.get;

  @override
  Future<void> init() async {
    await super.init();

    var numberOfChanges = await updateAll(
      where: (trip) => !trip.hasTimeZone(),
      apply: (trip) => addOrUpdate(
        trip..timeZone = TimeManager.get.currentTimeZone,
        notify: false,
      ),
    );
    _log.d("Added time zones to $numberOfChanges trips");

    // TODO: Remove (#696)
    numberOfChanges = await updateAll(
      where: (trip) =>
          trip.hasAtmosphere() && trip.atmosphere.hasDeprecations(),
      apply: (trip) async => await addOrUpdate(
        trip..atmosphere.clearDeprecations(),
        notify: false,
      ),
    );
    _log.d("Updated $numberOfChanges deprecated atmosphere objects");
  }

  @override
  Trip entityFromBytes(List<int> bytes) => Trip.fromBuffer(bytes);

  @override
  Id id(Trip entity) => entity.id;

  @override
  String name(Trip entity) => entity.name;

  @override
  String displayName(BuildContext context, Trip entity) {
    if (isNotEmpty(name(entity))) {
      return name(entity);
    }
    return entity.elapsedDisplayValue(context);
  }

  @override
  String get tableName => "trip";

  List<Trip> trips(
    BuildContext context, {
    String? filter,
    TripFilterOptions? opt,
  }) {
    opt ??= TripFilterOptions();

    if (!opt.hasCurrentTimeZone()) {
      opt.currentTimeZone = TimeManager.get.currentTimeZone;
    }

    if (!opt.hasCurrentTimestamp()) {
      opt.currentTimestamp = Int64(TimeManager.get.currentTimestamp);
    }

    // There are some "all" fields required by isolatedFilteredCatches. Set
    // them here if they aren't already set.
    if (opt.allTrips.isEmpty) {
      opt.allTrips.addEntries(uuidMapEntries());
    } else {
      _log.d("Trip filter options already includes allTrips");
    }

    return isolatedFilteredTrips(
      opt,
    ).where((trip) => matchesFilter(trip.id, context, filter)).toList();
  }

  /// A method that filters a list of given trips. This method is static, and
  /// cannot depend on [BuildContext] so it can be run inside [compute]
  /// (Isolate). It is not, however, _required_ to be run in an isolate.
  ///
  /// Note that at this time, this method _does not_ support localized text
  /// filtering. For searching, use [trips].
  static List<Trip> isolatedFilteredTrips(TripFilterOptions opt) {
    assert(isNotEmpty(opt.currentTimeZone));
    assert(opt.hasCurrentTimestamp());

    List<Trip> trips = opt.allTrips.values.toList();

    if (opt.hasDateRange() || opt.allTrips.isNotEmpty) {
      if (opt.hasDateRange() && !opt.dateRange.hasTimeZone()) {
        opt.dateRange.timeZone = opt.currentTimeZone;
      }

      trips = trips.where((trip) {
        if (opt.hasDateRange() &&
            !opt.dateRange.contains(trip.startTimestamp.toInt())) {
          return false;
        }

        if (opt.tripIds.isNotEmpty && !opt.tripIds.contains(trip.id)) {
          return false;
        }

        return true;
      }).toList();
    }

    trips.sort((lhs, rhs) => rhs.startTimestamp.compareTo(lhs.startTimestamp));
    return trips;
  }

  /// Adds or updates [entity]. When [setImages] is true, [entity]'s image
  /// names are replaced with [imageFiles], which clears all images if
  /// [imageFiles] is empty. Clearing images must be explicit, so [setImages]
  /// defaults to false and existing image names are left untouched.
  @override
  Future<bool> addOrUpdate(
    Trip entity, {
    List<File> imageFiles = const [],
    bool notify = true,
    bool setImages = false,
  }) async {
    if (setImages) {
      entity.imageNames.clear();
      entity.imageNames.addAll(
        await _imageManager.save(imageFiles, compress: true),
      );
    }

    return super.addOrUpdate(entity, notify: notify);
  }

  @override
  bool matchesFilter(Id id, BuildContext context, String? filter) {
    var trip = entity(id);
    if (trip == null) {
      return false;
    }

    return super.matchesFilter(trip.id, context, filter) ||
        CatchManager.get.idsMatchFilter(trip.catchIds, context, filter) ||
        _speciesManager.idsMatchFilter(
          trip.catchesPerSpecies.map((e) => e.entityId).toList(),
          context,
          filter,
        ) ||
        _fishingSpotManager.idsMatchFilter(
          trip.catchesPerFishingSpot.map((e) => e.entityId).toList(),
          context,
          filter,
        ) ||
        _anglerManager.idsMatchFilter(
          trip.catchesPerAngler.map((e) => e.entityId).toList(),
          context,
          filter,
        ) ||
        _baitManager.attachmentsMatchesFilter(
          trip.catchesPerBait.map((e) => e.attachment).toList(),
          filter,
          context,
        ) ||
        _waterClarityManager.matchesFilter(
          trip.waterClarityId,
          context,
          filter,
        ) ||
        (trip.hasNotes() && containsTrimmedLowerCase(trip.notes, filter!)) ||
        (trip.hasAtmosphere() &&
            trip.atmosphere.matchesFilter(context, filter)) ||
        (trip.hasTide() && trip.tide.matchesFilter(context, filter!)) ||
        filterMatchesEntityValues(
          trip.customEntityValues,
          context,
          filter,
          _customEntityManager,
        ) ||
        trip.waterDepth.matchesFilter(context, filter) ||
        trip.waterTemperature.matchesFilter(context, filter);
  }

  String deleteMessage(BuildContext context, Trip trip) {
    return L10n.get.app.tripListPageDeleteMessage(displayName(context, trip));
  }

  /// Returns the total number of [CustomEntityValue] objects associated with
  /// [Trip] objects and [customEntityId].
  int numberOfCustomEntityValues(Id customEntityId) {
    return entityValuesCount<Trip>(
      list(),
      customEntityId,
      (trip) => trip.customEntityValues,
    );
  }

  int numberOfCatches(Trip trip) {
    return isolatedNumberOfCatches(trip, (id) => CatchManager.get.entity(id));
  }

  /// A method that returns the number of catches associated with a given [Trip].
  /// This method is static, and cannot depend on [BuildContext] so it can be run
  /// inside [compute] (Isolate). It is not, however, _required_ to be run in an
  /// isolate.
  static int isolatedNumberOfCatches(
    Trip trip,
    Catch? Function(Id) fetchCatch,
  ) {
    if (trip.catchesPerSpecies.isEmpty) {
      // If catchesPerSpecies is not set, add up attached catch quantities.
      return trip.catchIds.fold<int>(0, (prev, e) {
        var cat = fetchCatch(e);
        return prev + (cat == null ? 0 : catchQuantity(cat));
      });
    } else {
      // Don't need to include attached catch quantities here because they are
      // automatically added to catchesPerSpecies when the trip is created.
      return trip.catchesPerSpecies.fold<int>(0, (prev, e) => prev + e.value);
    }
  }

  bool isCatchIdInTrip(Id id) =>
      list().where((e) => e.catchIds.contains(id)).isNotEmpty;
}
