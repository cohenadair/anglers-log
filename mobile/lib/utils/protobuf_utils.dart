import "dart:math" as math;
import 'dart:typed_data';

import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/managers/time_manager.dart';
import 'package:adair_flutter_lib/utils/date_time.dart';
import 'package:adair_flutter_lib/utils/log.dart';
import 'package:adair_flutter_lib/utils/string.dart';
import 'package:collection/collection.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:fixnum/fixnum.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/map/map_utils.dart';
import 'package:mobile/utils/bool_utils.dart';
import 'package:mobile/utils/report_utils.dart';
import 'package:protobuf/protobuf.dart';
import 'package:quiver/strings.dart';
import 'package:timezone/timezone.dart';
import 'package:uuid/uuid.dart';

import '../custom_entity_manager.dart';
import '../model/fraction.dart';
import '../model/gen/anglers_log.pb.dart';
import '../pages/picker_page.dart';
import '../user_preference_manager.dart';
import '../utils/string_utils.dart';
import '../widgets/multi_measurement_input.dart';
import 'catch_utils.dart';
import 'number_utils.dart';

const _log = Log("ProtobufUtils");

/// Returns the number of occurrences of [customEntityId] in [entities].
int entityValuesCount<T>(
  List<T> entities,
  Id customEntityId,
  List<CustomEntityValue> Function(T) getValues,
) {
  var result = 0;
  for (var entity in entities) {
    var values = getValues(entity);
    if (values.isNotEmpty) {
      for (var value in values) {
        if (value.customEntityId == customEntityId) {
          result++;
        }
      }
    }
  }
  return result;
}

bool filterMatchesEntityValues(
  List<CustomEntityValue> values,
  BuildContext context,
  String? filter,
  CustomEntityManager customEntityManager,
) {
  if (isEmpty(filter)) {
    return true;
  }

  for (var value in values) {
    if (customEntityManager.matchesFilter(
          value.customEntityId,
          context,
          filter,
        ) ||
        (isNotEmpty(value.value) &&
            value.value.toLowerCase().contains(filter!.toLowerCase()))) {
      return true;
    }
  }

  return false;
}

/// Converts the given [keyValues] map into a list of [CustomEntityValue]
/// objects.
List<CustomEntityValue> entityValuesFromMap(Map<Id, dynamic>? keyValues) {
  if (keyValues == null) {
    return [];
  }

  var result = <CustomEntityValue>[];

  for (var entry in keyValues.entries) {
    if (entry.value == null ||
        (entry.value is String && isEmpty(entry.value))) {
      continue;
    }

    result.add(
      CustomEntityValue()
        ..customEntityId = entry.key
        ..value = entry.value.toString(),
    );
  }

  return result;
}

dynamic valueForCustomEntityType(
  CustomEntity_Type type,
  CustomEntityValue value, [
  BuildContext? context,
]) {
  switch (type) {
    case CustomEntity_Type.number:
    // Fallthrough.
    case CustomEntity_Type.text:
      return value.value;
    case CustomEntity_Type.boolean:
      var boolValue = compareAsciiLowerCase(value.value, "true") == 0;
      return context == null ? boolValue : boolValue.displayValue(context);
  }
}

Id randomId() => Id()..uuid = const Uuid().v4();

/// Parses [idString] into an [Id] object. Throws an [AssertionError] if
/// [idString] is null or empty, or if [idString] isn't a valid UUID.
Id parseId(String idString) {
  assert(isNotEmpty(idString));

  var uuid = Uuid.unparse(Uuid.parse(idString));
  if (uuid == Namespace.nil.value) {
    throw ArgumentError("Input String is not a valid UUID: $idString");
  }

  return Id()..uuid = uuid;
}

Id? safeParseId(String idString) {
  try {
    return parseId(idString);
  } on Exception catch (_) {
    return null;
  }
}

/// Returns true if [item] exists in [items], where if [item] is of type
/// [GeneratedMessage], only the [id] property is checked. For more details
/// see [indexOfEntityIdOrOther].
bool containsEntityIdOrOther(Iterable iterable, dynamic item) {
  return indexOfEntityIdOrOther(iterable.toList(), item) >= 0;
}

/// Returns the index of [item] in [items], or -1 if it doesn't exist.
///
/// All protobuf entity objects include an [id] property. Protobuf doesn't have
/// inheritance, though, so we can't use a parent or abstract class with an [id]
/// property. Instead, we explicitly access the [id] property of [item]. If
/// [item] doesn't have an [id] property, [List.indexOf] is returned.
///
/// Note that all protobuf objects override [==] such that deep comparisons
/// work. This method is different in that it only compares objects' [id]
/// property. It is useful for matching items whose fields may have changed,
/// such as being edited by the user.
///
/// This method will throw an exception if [item] is of type [GeneratedMessage],
/// but does not have an [id] property.
int indexOfEntityIdOrOther(List<dynamic> list, dynamic item) {
  if (item is! GeneratedMessage) {
    return list.indexOf(item);
  }

  for (var i = 0; i < list.length; i++) {
    // For non-GeneratedMessage objects in list, use ==.
    if (list[i] is! GeneratedMessage) {
      if (list[i] == item) {
        return i;
      }
      continue;
    }

    if (list[i].id == (item as dynamic).id) {
      return i;
    }
  }

  return -1;
}

Set<T> _selectable<T>(List<T> values, List<T> excludeValues) {
  return Set.of(values)..removeWhere((value) => excludeValues.contains(value));
}

List<PickerPageItem<T>> _pickerItems<T>(
  BuildContext context,
  List<T> values,
  List<T> excludeValues,
  String Function(BuildContext, T) displayName, {
  bool sort = true,
}) {
  var modifiedList = _selectable(values, excludeValues).toList();

  if (sort) {
    modifiedList.sort(
      (rhs, lhs) =>
          displayName(context, rhs).compareTo(displayName(context, lhs)),
    );
  }

  return modifiedList.map((value) {
    return PickerPageItem<T>(title: displayName(context, value), value: value);
  }).toList();
}

extension Atmospheres on Atmosphere {
  TZDateTime sunriseDateTime(BuildContext context) =>
      TimeManager.get.dateTime(sunriseTimestamp.toInt(), timeZone);

  TZDateTime sunsetDateTime(BuildContext context) =>
      TimeManager.get.dateTime(sunsetTimestamp.toInt(), timeZone);

  String displaySunriseTimestamp(BuildContext context) =>
      formatTimeMillis(context, sunriseTimestamp, timeZone);

  String displaySunsetTimestamp(BuildContext context) =>
      formatTimeMillis(context, sunsetTimestamp, timeZone);

  bool matchesFilter(BuildContext context, String? filter) {
    if (isEmpty(filter)) {
      return false;
    }

    var searchString = "";

    if (hasTemperature()) {
      searchString += " ${temperature.displayValue(context)}";
      searchString += " ${temperature.filterString(context)}";
    }

    if (hasWindSpeed()) {
      searchString += " ${windSpeed.displayValue(context)}";
      searchString += " ${windSpeed.filterString(context)}";
    }

    if (hasPressure()) {
      searchString += " ${pressure.displayValue(context)}";
      searchString += " ${pressure.filterString(context)}";
    }

    if (hasVisibility()) {
      searchString += " ${visibility.displayValue(context)}";
      searchString += " ${visibility.filterString(context)}";
    }

    if (skyConditions.isNotEmpty) {
      searchString += " ${skyConditions.join(" ")}";
    }

    if (hasWindDirection()) {
      searchString += " ${windDirection.filterString(context)}";
      searchString += " ${L10n.get.app.keywordsWindDirection}";
    }

    if (hasHumidity()) {
      searchString += " ${humidity.filterString(context)}";
      searchString += " ${L10n.get.app.keywordsAirHumidity}";
    }

    if (hasMoonPhase()) {
      searchString += " ${moonPhase.displayName(context)}";
      searchString += " ${L10n.get.app.keywordsMoon}";
    }

    if (hasSunsetTimestamp()) {
      searchString += " ${L10n.get.app.keywordsSunset}";
    }

    if (hasSunriseTimestamp()) {
      searchString += " ${L10n.get.app.keywordsSunrise}";
    }

    return containsTrimmedLowerCase(searchString, filter!);
  }

  bool hasDeprecations() {
    return hasTemperatureDeprecated() ||
        hasWindSpeedDeprecated() ||
        hasPressureDeprecated() ||
        hasHumidityDeprecated() ||
        hasVisibilityDeprecated();
  }

  void clearDeprecations() {
    if (hasTemperatureDeprecated()) {
      temperature = MultiMeasurement(
        system: UserPreferenceManager.get.airTemperatureSystem,
        mainValue: temperatureDeprecated,
      );
      clearTemperatureDeprecated();
    }

    if (hasWindSpeedDeprecated()) {
      windSpeed = MultiMeasurement(
        system: UserPreferenceManager.get.windSpeedSystem,
        mainValue: windSpeedDeprecated,
      );
      clearWindSpeedDeprecated();
    }

    if (hasPressureDeprecated()) {
      pressure = MultiMeasurement(
        system: UserPreferenceManager.get.airPressureSystem,
        mainValue: pressureDeprecated,
      );
      clearPressureDeprecated();
    }

    if (hasHumidityDeprecated()) {
      humidity = MultiMeasurement(mainValue: humidityDeprecated);
      clearHumidityDeprecated();
    }

    if (hasVisibilityDeprecated()) {
      visibility = MultiMeasurement(
        system: UserPreferenceManager.get.airVisibilitySystem,
        mainValue: visibilityDeprecated,
      );
      clearVisibilityDeprecated();
    }
  }
}

extension Baits on Bait {
  BaitAttachment toAttachment() => BaitAttachment(baitId: id);

  /// Returns the name of the image used for the [Bait]. If the [Bait] doesn't
  /// have an image, its list [BaitVariant]s is checked. Returns null if no
  /// images are found.
  String? get displayImageName {
    if (hasImageName()) {
      return imageName;
    } else if (variants.isNotEmpty) {
      return variants.firstWhereOrNull((e) => e.hasImageName())?.imageName;
    }
    return null;
  }
}

extension BaitAttachments on BaitAttachment {
  static BaitAttachment fromPbMapKey(String key) {
    var ids = key.split(".");
    for (var id in ids) {
      if (safeParseId(id) == null) {
        _log.w("Invalid protobuf map key: $key");
        return BaitAttachment();
      }
    }

    if (ids.length == 1) {
      return BaitAttachment(baitId: Id(uuid: ids[0]));
    } else if (ids.length == 2) {
      return BaitAttachment(
        baitId: Id(uuid: ids[0]),
        variantId: Id(uuid: ids[1]),
      );
    }

    _log.w("Invalid protobuf map key: $key");
    return BaitAttachment();
  }

  String toPbMapKey() =>
      "${baitId.uuid}${hasVariantId() ? ".${variantId.uuid}" : ""}";
}

extension BaitTypes on Bait_Type {
  String displayName(BuildContext context) {
    switch (this) {
      case Bait_Type.artificial:
        return L10n.get.app.baitTypeArtificial;
      case Bait_Type.real:
        return L10n.get.app.baitTypeReal;
      case Bait_Type.live:
        return L10n.get.app.baitTypeLive;
    }
    throw ArgumentError("Invalid input: $this");
  }

  String filterString(BuildContext context) => displayName(context);
}

extension BaitVariants on BaitVariant {
  BaitAttachment toAttachment() =>
      BaitAttachment(baitId: baseId, variantId: id);

  String? diveDepthDisplayValue(BuildContext context) {
    if (hasMinDiveDepth() && hasMaxDiveDepth()) {
      return "${minDiveDepth.displayValue(context)} - "
          "${maxDiveDepth.displayValue(context)}";
    } else if (hasMinDiveDepth()) {
      return minDiveDepth.displayValue(context);
    } else if (hasMaxDiveDepth()) {
      return maxDiveDepth.displayValue(context);
    } else {
      return null;
    }
  }
}

extension Catches on Catch {
  TZDateTime dateTime(BuildContext context) =>
      TimeManager.get.dateTime(timestamp.toInt(), timeZone);

  String displayTimestamp(BuildContext context) =>
      formatTimestamp(context, timestamp.toInt(), timeZone);

  String dateTimeSearchString(BuildContext context) =>
      timestampToSearchString(context, timestamp.toInt(), timeZone);

  /// The time zone name formatted for display. Formats the name directly
  /// rather than using TimeZoneLocation, which throws if the name doesn't
  /// exist in this device's time zone database.
  String get displayTimeZone => timeZone.replaceAll("_", " ");
}

extension Ids on Id {
  static bool isValid(Id? id) => id != null && isNotEmpty(id.uuid);

  static bool isNotValid(Id? id) => !isValid(id);

  List<int> get bytes => Uuid.parse(uuid);

  Uint8List get uint8List => Uint8List.fromList(bytes);
}

extension IdList on List<Id> {
  Iterable<String> toUuids() => map((e) => e.uuid);
}

extension FishingSpots on FishingSpot {
  static LatLngBounds? mapBounds(Iterable<FishingSpot> fishingSpots) =>
      LatLngBoundsExt.fromLatLngs(fishingSpots.map((e) => e.latLng));

  LatLng get latLng => LatLng(lat: lat, lng: lng);
}

extension MeasurementSystems on MeasurementSystem {
  String displayName(BuildContext context) {
    switch (this) {
      case MeasurementSystem.imperial_whole:
        return L10n.get.app.measurementSystemImperial;
      case MeasurementSystem.imperial_decimal:
        return L10n.get.app.measurementSystemImperialDecimal;
      case MeasurementSystem.metric:
        return L10n.get.app.measurementSystemMetric;
    }
    throw ArgumentError("Invalid input: $this");
  }

  bool get isMetric => this == MeasurementSystem.metric;

  bool get isImperialWhole => this == MeasurementSystem.imperial_whole;

  Unit get lengthUnit => isMetric ? Unit.centimeters : Unit.inches;

  Unit get weightUnit => isMetric ? Unit.kilograms : Unit.pounds;

  Unit get heightUnit => isMetric ? Unit.meters : Unit.feet;
}

extension Measurements on Measurement {
  String displayValue(BuildContext context, [int? decimalPlaces]) {
    var unitString = "";
    if (hasUnit()) {
      unitString =
          "${unit.hasPreSpace ? " " : ""}"
          "${unit.shorthandDisplayName(context)}";
    }
    return unit.showsFirst
        ? "$unitString${stringValue(decimalPlaces)}"
        : "${stringValue(decimalPlaces)}$unitString";
  }

  String stringValue([int? decimalPlaces]) =>
      value.displayValue(decimalPlaces: decimalPlaces);

  String filterString(BuildContext context) =>
      "${displayValue(context)} ${unit.filterString(context)}";

  bool _unitsMatch(Measurement other) {
    if (hasUnit() && other.hasUnit() && unit != other.unit) {
      // This can legitimately happen if the user creates entities, then changes
      // units later.
      return false;
    }
    return true;
  }

  bool operator >(Measurement other) =>
      _unitsMatch(other) && value > other.value;

  bool operator >=(Measurement other) =>
      _unitsMatch(other) && value >= other.value;

  bool operator <(Measurement other) =>
      _unitsMatch(other) && value < other.value;

  bool operator <=(Measurement other) =>
      _unitsMatch(other) && value <= other.value;
}

extension MultiMeasurements on MultiMeasurement {
  /// Returns a [MultiMeasurement] object representing the average of
  /// [measurements] in the given unit. All items in [measurements] that aren't
  /// of the same unit will be converted.
  static MultiMeasurement? average(
    List<MultiMeasurement> measurements,
    MeasurementSystem system,
    Unit unit,
  ) {
    var values = _decimalValues(measurements, unit);
    return values.isEmpty
        ? null
        : unit.toMultiMeasurement(values.average, system);
  }

  /// Returns a [MultiMeasurement] object representing the maximum value of
  /// [measurements] in the given unit and system.
  static MultiMeasurement? max(
    List<MultiMeasurement> measurements,
    MeasurementSystem system,
    Unit unit,
  ) {
    var values = _decimalValues(measurements, unit);
    return values.isEmpty
        ? null
        : unit.toMultiMeasurement(values.reduce(math.max), system);
  }

  /// Returns a [MultiMeasurement] object representing the total value of
  /// [measurements] in the given unit.
  static MultiMeasurement? sum(
    List<MultiMeasurement> measurements,
    MeasurementSystem system,
    Unit unit,
  ) {
    var values = _decimalValues(measurements, unit);
    return values.isEmpty
        ? null
        : unit.toMultiMeasurement(
            values.reduce((total, e) => total += e),
            system,
          );
  }

  /// Converts a collection of [MultiMeasurement] objects to a double, in
  /// [unit].
  static Iterable<double> _decimalValues(
    Iterable<MultiMeasurement> measurements,
    Unit unit,
  ) {
    if (measurements.isEmpty) {
      return [];
    }

    // Convert all values into decimals of the correct unit.
    var values = <double>[];
    for (var measurement in measurements) {
      var value = measurement._toDecimalIfNeeded();
      if (value.hasMainValue() && value.mainValue.hasValue()) {
        values.add(
          unit.convertFrom(value.mainValue.unit, value.mainValue.value),
        );
      }
    }

    return values;
  }

  bool get isSet => hasMainValue() || hasFractionValue();

  /// Returns the user-visible value for the [MultiMeasurement].
  ///
  /// If [resultFormat] is not empty, it is returned with the value inserted.
  /// This method assumes [resultFormat] has one %s replacement.
  ///
  /// If [ifZero] is not empty, [ifZero] is returned if the calculated result
  /// == "0" (i.e. an empty protobuf object, or object without a unit).
  String displayValue(
    BuildContext context, {
    String Function(String)? resultFormat,
    String? ifZero,
    bool includeFraction = true,
    int? mainDecimalPlaces,
  }) {
    String formatResult(String result) {
      if (resultFormat != null) {
        result = resultFormat(result);
      }

      // It's possible the main value is actually negative; in which case, an
      // additional dash is not needed.
      if (isNegative && !result.startsWith("-")) {
        result = "-$result";
      }

      return result;
    }

    // Inches require a different format than other measurements due to the
    // fraction not having its own unit. The different format only applies
    // when a fraction is set.
    var fraction = Fraction.fromValue(fractionValue.value);
    if (mainValue.hasUnit() &&
        mainValue.unit == Unit.inches &&
        fraction != Fraction.zero) {
      var unit = mainValue.unit.shorthandDisplayName(context);
      return formatResult(
        "${mainValue.stringValue()} ${fraction.symbol} $unit",
      );
    }

    var result = "";
    if (hasMainValue()) {
      result += mainValue.displayValue(context, mainDecimalPlaces);
    }

    if (includeFraction &&
        hasFractionValue() &&
        fractionValue.hasValue() &&
        fractionValue.value > 0) {
      result +=
          "${hasMainValue() ? " " : ""}${fractionValue.displayValue(context)}";
    }

    if (isNotEmpty(ifZero) && (result == "0" || result.isEmpty)) {
      return formatResult(ifZero!);
    }

    return formatResult(result);
  }

  String filterString(BuildContext context) {
    var result = "";
    if (hasMainValue()) {
      result += " ${mainValue.filterString(context)}";
    }
    if (hasFractionValue()) {
      result += " ${fractionValue.filterString(context)}";
    }
    return result.trim();
  }

  bool matchesFilter(BuildContext context, String? filter) {
    if (filter == null || !isSet) {
      return false;
    }

    var searchString =
        "${displayValue(context)} "
        "${filterString(context)}";

    return containsTrimmedLowerCase(searchString, filter);
  }

  /// Converts this [MultiMeasurement] to the given [MeasurementSystem] with
  /// [mainUnit]. All values are converted to their target units.
  MultiMeasurement convertToSystem(MeasurementSystem system, Unit mainUnit) {
    var decimal = _toDecimalIfNeeded();
    var converted = mainUnit.convertFrom(
      decimal.mainValue.unit,
      decimal.mainValue.value,
    );
    return mainUnit.toMultiMeasurement(converted, system);
  }

  /// Converts this [MultiMeasurement] to the given [MultiMeasurement] system
  /// and units. Values are remained unchanged; however, whole fraction values
  /// (i.e. ounces) are converted to decimal and added to the main value where
  /// required.
  MultiMeasurement convertUnitsOnly(MultiMeasurement fromMeasurement) {
    var decimal = _toDecimalIfNeeded();
    return fromMeasurement.mainValue.unit.toMultiMeasurement(
      decimal.mainValue.value,
      fromMeasurement.system,
    );
  }

  bool _compare(
    MultiMeasurement other, {
    bool checkEquals = false,
    required bool Function(Measurement, Measurement) comparator,
  }) {
    // Convert values to decimal for easy comparison.
    var lhs = _toDecimalIfNeeded();
    var rhs = other._toDecimalIfNeeded();

    if (checkEquals && lhs == rhs) {
      return true;
    }

    // Note that unit comparison is done in Measurement operator overrides, so
    // there's no need to do it here.
    return comparator(lhs.mainValue, rhs.mainValue);
  }

  MultiMeasurement _toDecimalIfNeeded() {
    if (system != MeasurementSystem.imperial_whole) {
      return this;
    }

    var result = deepCopy();
    result.system = MeasurementSystem.imperial_decimal;

    if (result.hasFractionValue() && result.fractionValue.hasValue()) {
      // Protobuf default values are immutable. Ensure a mutable version is
      // available, and has the correct unit.
      if (!result.hasMainValue()) {
        result.mainValue = Measurement();

        // Fraction values without a unit are fractions of an inch, whose main
        // unit is also inches. See MultiMeasurementInputController.value.
        var mainUnit = result.fractionValue.hasUnit()
            ? result.fractionValue.unit.mainUnit
            : Unit.inches;
        if (mainUnit != null) {
          result.mainValue.unit = mainUnit;
        }
      }

      result.mainValue.value =
          result.mainValue.value +
          result.fractionValue.unit.toDecimal(result.fractionValue.value);
      result.clearFractionValue();
    }

    return result;
  }

  int compareTo(MultiMeasurement other) {
    if (this < other) {
      return -1;
    } else if (this == other) {
      return 0;
    } else {
      return 1;
    }
  }

  bool operator <(MultiMeasurement other) {
    return _compare(other, comparator: (lhs, rhs) => lhs < rhs);
  }

  bool operator <=(MultiMeasurement other) {
    return _compare(
      other,
      checkEquals: true,
      comparator: (lhs, rhs) => lhs <= rhs,
    );
  }

  bool operator >(MultiMeasurement other) {
    return _compare(other, comparator: (lhs, rhs) => lhs > rhs);
  }

  bool operator >=(MultiMeasurement other) {
    return _compare(
      other,
      checkEquals: true,
      comparator: (lhs, rhs) => lhs >= rhs,
    );
  }
}

extension NumberBoundaries on NumberBoundary {
  String displayName(BuildContext context) {
    switch (this) {
      case NumberBoundary.number_boundary_any:
        return L10n.get.app.numberBoundaryAny;
      case NumberBoundary.less_than:
        return L10n.get.app.numberBoundaryLessThan;
      case NumberBoundary.less_than_or_equal_to:
        return L10n.get.app.numberBoundaryLessThanOrEqualTo;
      case NumberBoundary.equal_to:
        return L10n.get.app.numberBoundaryEqualTo;
      case NumberBoundary.greater_than:
        return L10n.get.app.numberBoundaryGreaterThan;
      case NumberBoundary.greater_than_or_equal_to:
        return L10n.get.app.numberBoundaryGreaterThanOrEqualTo;
      case NumberBoundary.range:
        return L10n.get.app.numberBoundaryRange;
    }
    throw ArgumentError("Invalid input: $this");
  }
}

extension NumberFilters on NumberFilter {
  bool get isSet =>
      hasBoundary() && ((hasFrom() && from.isSet) || (hasTo() && to.isSet));

  String displayValue(BuildContext context) {
    String Function(String)? callback;
    switch (boundary) {
      case NumberBoundary.number_boundary_any:
        return L10n.get.app.numberBoundaryAny;
      case NumberBoundary.less_than:
        callback = L10n.get.app.numberBoundaryLessThanValue;
        break;
      case NumberBoundary.less_than_or_equal_to:
        callback = L10n.get.app.numberBoundaryLessThanOrEqualToValue;
        break;
      case NumberBoundary.equal_to:
        callback = L10n.get.app.numberBoundaryEqualToValue;
        break;
      case NumberBoundary.greater_than:
        callback = L10n.get.app.numberBoundaryGreaterThanValue;
        break;
      case NumberBoundary.greater_than_or_equal_to:
        callback = L10n.get.app.numberBoundaryGreaterThanOrEqualToValue;
        break;
      case NumberBoundary.range:
        if (hasFrom() && hasTo()) {
          return L10n.get.app.numberBoundaryRangeValue(
            from.displayValue(context),
            to.displayValue(context),
          );
        } else {
          _log.w("Invalid range; missing start or end value");
          return L10n.get.app.numberBoundaryAny;
        }
    }

    if (callback != null && hasFrom()) {
      return callback(from.displayValue(context));
    } else {
      _log.w("Invalid start value for boundary: $boundary");
      return L10n.get.app.numberBoundaryAny;
    }
  }

  bool containsMultiMeasurement(MultiMeasurement measurement) {
    switch (boundary) {
      case NumberBoundary.number_boundary_any:
        return true;
      case NumberBoundary.less_than:
        return measurement < from;
      case NumberBoundary.less_than_or_equal_to:
        return measurement <= from;
      case NumberBoundary.equal_to:
        return measurement == from;
      case NumberBoundary.greater_than:
        return measurement > from;
      case NumberBoundary.greater_than_or_equal_to:
        return measurement >= from;
      case NumberBoundary.range:
        return measurement >= from && measurement <= to;
    }
    return false;
  }

  bool containsMeasurement(Measurement measurement, MeasurementSystem? system) {
    var multiMeasurement = MultiMeasurement();

    if (system != null) {
      multiMeasurement.system = system;
    }

    if (measurement.hasValue()) {
      multiMeasurement.mainValue = measurement;
    }

    return containsMultiMeasurement(multiMeasurement);
  }

  bool containsInt(int value) {
    return containsMeasurement(Measurement(value: value.toDouble()), null);
  }
}

extension Periods on Period {
  static Set<Period> selectable() {
    return _selectable<Period>([
      // Don't use Period.values here because we need to maintain order.
      Period.dawn,
      Period.morning,
      Period.midday,
      Period.afternoon,
      Period.evening,
      Period.dusk,
      Period.night,
    ], []);
  }

  static Set<int> selectableValues() {
    return selectable().map((e) => e.value).toSet();
  }

  static List<PickerPageItem<Period>> pickerItems(BuildContext context) {
    return _pickerItems(
      context,
      Periods.selectable().toList(),
      [],
      (context, period) => period.displayName(context),
      sort: false,
    );
  }

  static int Function(Period, Period) nameComparator(BuildContext context) {
    return (lhs, rhs) => ignoreCaseAlphabeticalComparator(
      lhs.displayName(context),
      rhs.displayName(context),
    );
  }

  String displayName(BuildContext context) {
    switch (this) {
      case Period.period_all:
        return L10n.get.app.all;
      case Period.period_none:
        return L10n.get.app.none;
      case Period.dawn:
        return L10n.get.app.periodDawn;
      case Period.morning:
        return L10n.get.app.periodMorning;
      case Period.midday:
        return L10n.get.app.periodMidday;
      case Period.afternoon:
        return L10n.get.app.periodAfternoon;
      case Period.evening:
        return L10n.get.app.periodEvening;
      case Period.dusk:
        return L10n.get.app.periodDusk;
      case Period.night:
        return L10n.get.app.periodNight;
    }
    throw ArgumentError("Invalid input: $this");
  }
}

extension PeriodList on List<Period> {
  Iterable<int> values() => map((e) => e.value);
}

extension Seasons on Season {
  /// Returns a [Season] from the given date and latitude. The Meteorological
  /// definition is used to calculate seasons:
  ///   - https://en.wikipedia.org/wiki/Season#Meteorological
  static Season? from(TZDateTime dateTime, double? lat) {
    if (lat == null) {
      return null;
    }

    var isNorth = lat > 0;
    var winterSummer = [12, 1, 2];
    var springAutumn = [3, 4, 5];
    var summerWinter = [6, 7, 8];
    var autumnSpring = [9, 10, 11];

    if (winterSummer.contains(dateTime.month)) {
      return isNorth ? Season.winter : Season.summer;
    } else if (springAutumn.contains(dateTime.month)) {
      return isNorth ? Season.spring : Season.autumn;
    } else if (summerWinter.contains(dateTime.month)) {
      return isNorth ? Season.summer : Season.winter;
    } else if (autumnSpring.contains(dateTime.month)) {
      return isNorth ? Season.autumn : Season.spring;
    } else {
      _log.w("Unknown month: ${dateTime.month}");
    }

    return null;
  }

  static Set<Season> selectable() {
    return _selectable<Season>(Season.values, [
      Season.season_none,
      Season.season_all,
    ]);
  }

  static Set<int> selectableValues() {
    return selectable().map((e) => e.value).toSet();
  }

  static List<PickerPageItem<Season>> pickerItems(BuildContext context) {
    return _pickerItems(
      context,
      Seasons.selectable().toList(),
      [],
      (context, season) => season.displayName(context),
      sort: false,
    );
  }

  static int Function(Season, Season) nameComparator(BuildContext context) {
    return (lhs, rhs) => ignoreCaseAlphabeticalComparator(
      lhs.displayName(context),
      rhs.displayName(context),
    );
  }

  String displayName(BuildContext context) {
    switch (this) {
      case Season.season_all:
        return L10n.get.app.all;
      case Season.season_none:
        return L10n.get.app.none;
      case Season.winter:
        return L10n.get.app.seasonWinter;
      case Season.spring:
        return L10n.get.app.seasonSpring;
      case Season.summer:
        return L10n.get.app.seasonSummer;
      case Season.autumn:
        return L10n.get.app.seasonAutumn;
    }
    throw ArgumentError("Invalid input: $this");
  }
}

extension SeasonList on List<Season> {
  Iterable<int> values() => map((e) => e.value);
}

extension Units on Unit {
  static const _inchesPerFoot = 12.0;
  static const _ouncesPerPound = 16.0;

  String shorthandDisplayName(BuildContext context) {
    switch (this) {
      case Unit.feet:
        return L10n.get.app.unitFeet;
      case Unit.inches:
        return L10n.get.app.unitInches;
      case Unit.pounds:
        return L10n.get.app.unitPounds;
      case Unit.ounces:
        return L10n.get.app.unitOunces;
      case Unit.fahrenheit:
        return L10n.get.app.unitFahrenheit;
      case Unit.meters:
        return L10n.get.app.unitMeters;
      case Unit.centimeters:
        return L10n.get.app.unitCentimeters;
      case Unit.kilograms:
        return L10n.get.app.unitKilograms;
      case Unit.celsius:
        return L10n.get.app.unitCelsius;
      case Unit.miles_per_hour:
        return L10n.get.app.unitMilesPerHour;
      case Unit.kilometers_per_hour:
        return L10n.get.app.unitKilometersPerHour;
      case Unit.meters_per_second:
        return L10n.get.app.unitMetersPerSecond;
      case Unit.millibars:
        return L10n.get.app.unitMillibars;
      case Unit.pounds_per_square_inch:
        return L10n.get.app.unitPoundsPerSquareInch;
      case Unit.miles:
        return L10n.get.app.unitMiles;
      case Unit.kilometers:
        return L10n.get.app.unitKilometers;
      case Unit.percent:
        return L10n.get.app.unitPercent;
      case Unit.inch_of_mercury:
        return L10n.get.app.unitInchOfMercury;
      case Unit.x:
        return L10n.get.app.unitX;
      case Unit.aught:
        return L10n.get.app.unitAught;
      case Unit.pound_test:
        return L10n.get.app.unitPoundTest;
      case Unit.hashtag:
        return L10n.get.app.unitHashtag;
    }
    throw ArgumentError("Invalid input: $this");
  }

  String filterString(BuildContext context) {
    switch (this) {
      case Unit.feet:
        return L10n.get.app.keywordsDepthImperial;
      case Unit.inches:
        return L10n.get.app.keywordsLengthImperial;
      case Unit.pounds:
        return L10n.get.app.keywordsWeightImperial;
      case Unit.ounces:
        return L10n.get.app.keywordsWeightImperial;
      case Unit.fahrenheit:
        return L10n.get.app.keywordsTemperatureImperial;
      case Unit.meters:
        return L10n.get.app.keywordsDepthMetric;
      case Unit.centimeters:
        return L10n.get.app.keywordsLengthMetric;
      case Unit.kilograms:
        return L10n.get.app.keywordsWeightMetric;
      case Unit.celsius:
        return L10n.get.app.keywordsTemperatureMetric;
      case Unit.miles_per_hour:
        return L10n.get.app.keywordsSpeedImperial;
      case Unit.kilometers_per_hour:
        return L10n.get.app.keywordsSpeedMetric;
      case Unit.meters_per_second:
        return L10n.get.app.keywordsMetersPerSecond;
      case Unit.millibars:
        return L10n.get.app.keywordsAirPressureMetric;
      case Unit.pounds_per_square_inch:
        return L10n.get.app.keywordsAirPressureImperial;
      case Unit.miles:
        return L10n.get.app.keywordsAirVisibilityImperial;
      case Unit.kilometers:
        return L10n.get.app.keywordsAirVisibilityMetric;
      case Unit.percent:
        return L10n.get.app.keywordsPercent;
      case Unit.inch_of_mercury:
        return L10n.get.app.keywordsInchOfMercury;
      case Unit.x:
        return L10n.get.app.keywordsX;
      case Unit.aught:
        return L10n.get.app.keywordsAught;
      case Unit.pound_test:
        return L10n.get.app.keywordsPoundTest;
      case Unit.hashtag:
        return L10n.get.app.keywordsHashtag;
    }
    throw ArgumentError("Invalid input: $this");
  }

  /// True if this unit should include a space before the unit and after the
  /// value.
  bool get hasPreSpace {
    switch (this) {
      case Unit.feet:
      case Unit.inches:
      case Unit.pounds:
      case Unit.ounces:
      case Unit.meters:
      case Unit.centimeters:
      case Unit.kilograms:
      case Unit.miles_per_hour:
      case Unit.kilometers_per_hour:
      case Unit.meters_per_second:
      case Unit.millibars:
      case Unit.pounds_per_square_inch:
      case Unit.miles:
      case Unit.kilometers:
      case Unit.inch_of_mercury:
      case Unit.pound_test:
        return true;
      case Unit.celsius:
      case Unit.fahrenheit:
      case Unit.percent:
      case Unit.x:
      case Unit.aught:
      case Unit.hashtag:
        return false;
    }
    throw ArgumentError("Invalid input: $this");
  }

  /// True if this unit should be shown before the number value; false
  /// otherwise.
  bool get showsFirst {
    switch (this) {
      case Unit.feet:
      case Unit.inches:
      case Unit.pounds:
      case Unit.ounces:
      case Unit.meters:
      case Unit.centimeters:
      case Unit.kilograms:
      case Unit.miles_per_hour:
      case Unit.kilometers_per_hour:
      case Unit.meters_per_second:
      case Unit.millibars:
      case Unit.pounds_per_square_inch:
      case Unit.miles:
      case Unit.kilometers:
      case Unit.inch_of_mercury:
      case Unit.pound_test:
      case Unit.celsius:
      case Unit.fahrenheit:
      case Unit.percent:
      case Unit.x:
      case Unit.aught:
        return false;
      case Unit.hashtag:
        return true;
    }
    throw ArgumentError("Invalid input: $this");
  }

  bool canConvertToUnit(Unit unit) {
    switch (this) {
      case Unit.feet:
        return unit == Unit.meters;
      case Unit.inches:
        return unit == Unit.centimeters;
      case Unit.pounds:
      case Unit.ounces:
        return unit == Unit.kilograms;
      case Unit.fahrenheit:
        return unit == Unit.celsius;
      case Unit.meters:
        return unit == Unit.feet;
      case Unit.centimeters:
        return unit == Unit.inches;
      case Unit.kilograms:
        return unit == Unit.ounces || unit == Unit.pounds;
      case Unit.celsius:
        return unit == Unit.fahrenheit;
      case Unit.miles_per_hour:
        return unit == Unit.kilometers_per_hour ||
            unit == Unit.meters_per_second;
      case Unit.kilometers_per_hour:
        return unit == Unit.miles_per_hour || unit == Unit.meters_per_second;
      case Unit.meters_per_second:
        return unit == Unit.miles_per_hour || unit == Unit.kilometers_per_hour;
      case Unit.millibars:
        return unit == Unit.pounds_per_square_inch ||
            unit == Unit.inch_of_mercury;
      case Unit.pounds_per_square_inch:
        return unit == Unit.millibars || unit == Unit.inch_of_mercury;
      case Unit.inch_of_mercury:
        return unit == Unit.millibars || unit == Unit.pounds_per_square_inch;
      case Unit.miles:
        return unit == Unit.kilometers;
      case Unit.kilometers:
        return unit == Unit.miles;
      case Unit.percent:
        return unit == Unit.percent;
      // Units that can't be converted at all.
      case Unit.x:
      case Unit.aught:
      case Unit.pound_test:
      case Unit.hashtag:
        return false;
    }
    throw ArgumentError("Invalid input: $this");
  }

  double toDecimal(double value) {
    switch (this) {
      case Unit.inches:
        return value / _inchesPerFoot;
      case Unit.ounces:
        return value / _ouncesPerPound;
      // None of these units need to be converted to a decimal value; return
      // the raw value.
      case Unit.feet:
      case Unit.pounds:
      case Unit.fahrenheit:
      case Unit.meters:
      case Unit.centimeters:
      case Unit.kilograms:
      case Unit.celsius:
      case Unit.miles_per_hour:
      case Unit.kilometers_per_hour:
      case Unit.meters_per_second:
      case Unit.millibars:
      case Unit.pounds_per_square_inch:
      case Unit.miles:
      case Unit.kilometers:
      case Unit.percent:
      case Unit.inch_of_mercury:
      case Unit.x:
      case Unit.aught:
      case Unit.pound_test:
      case Unit.hashtag:
        return value;
    }
    throw ArgumentError("Invalid input: $this");
  }

  /// Returns a [MultiMeasurement] instance for this [Unit] with the given
  /// value. If a fractional unit exists for this [Unit], it will be used, and
  /// the resulting [MultiMeasurement.fractionValue] will be set.
  MultiMeasurement toMultiMeasurement(double value, MeasurementSystem system) {
    var result = MultiMeasurement(system: system);

    // Imperial whole is the only whole value that may have fractional values
    // (feet/inches, and pounds/ounces, for example).
    if (system == MeasurementSystem.imperial_whole) {
      var avgWhole = value.floorToDouble();
      if (value < 0) {
        avgWhole = value.ceilToDouble();

        // Handles the case where the overall value is between -1 and 0.
        result.isNegative = true;
      }

      result.mainValue = Measurement(unit: this, value: avgWhole);

      var modDivisor = math.max(1, avgWhole);
      if (this == Unit.inches) {
        result.fractionValue = Measurement(
          value: Fraction.fromValue(value.abs() % modDivisor).value,
        );
      } else if (fractionalUnit == null) {
        _log.w("Unit doesn't have a fractional unit: $this");
      } else if (fractionalUnit == Unit.ounces) {
        _calculateFractionValue(result, value, modDivisor, _ouncesPerPound);
      } else if (fractionalUnit == Unit.inches) {
        _calculateFractionValue(result, value, modDivisor, _inchesPerFoot);
      }
    } else {
      result.mainValue = Measurement(unit: this, value: value);
    }

    return result;
  }

  void _calculateFractionValue(
    MultiMeasurement measurement,
    double value,
    num modDivisor,
    double fractionalUnitsPerWhole,
  ) {
    var fractionValue = ((value.abs() % modDivisor) * fractionalUnitsPerWhole)
        .roundToDouble();

    // If rounding causes the value to equal 1 full whole value, reset fraction
    // value to 0 and move the main value 1 further from zero.
    if (fractionValue == fractionalUnitsPerWhole) {
      measurement.mainValue.value += value < 0 ? -1 : 1;
    } else {
      measurement.fractionValue = Measurement(
        unit: fractionalUnit,
        value: fractionValue,
      );
    }
  }

  /// Converts [value] to this [Unit]. The given [Unit] must be the
  /// [oppositeUnit] of the caller, otherwise [value] is returned unchanged.
  double convertFrom(Unit unit, double value) {
    if (unit == this) {
      return value;
    }

    if (!canConvertToUnit(unit)) {
      _log.w("Can't convert $unit to $this");
      return value;
    }

    switch (this) {
      // Fahrenheit to celsius.
      case Unit.celsius:
        return (value - 32) * (5 / 9);
      // Celsius to Fahrenheit.
      case Unit.fahrenheit:
        return value * (9 / 5) + 32;
      // Meters per second and miles per hour to kilometers per hour.
      case Unit.kilometers_per_hour:
        return value * (unit == Unit.miles_per_hour ? 1.609344 : 3.6);
      // Miles to kilometers.
      case Unit.kilometers:
        return value * 1.609344;
      // Miles/km per hour to meters per second.
      case Unit.meters_per_second:
        return value * (unit == Unit.miles_per_hour ? 0.44704 : 0.277778);
      // Meters per second and kilometers per hour to miles per hour.
      case Unit.miles_per_hour:
        return value * (unit == Unit.kilometers_per_hour ? 0.621371 : 2.23694);
      // Kilometers to miles
      case Unit.miles:
        return value / 1.609344;
      // Millibars to pounds per square inch and inch of mercury.
      case Unit.pounds_per_square_inch:
        return value * (unit == Unit.millibars ? 0.0145038 : 0.491154);
      case Unit.inch_of_mercury:
        return value * (unit == Unit.millibars ? 0.02953 : 2.03602);
      case Unit.millibars:
        return value *
            (unit == Unit.pounds_per_square_inch ? 68.9476 : 33.8639);
      // Inches to centimeters.
      case Unit.centimeters:
        return value * 2.54;
      // Centimeters to inches.
      case Unit.inches:
        return value * 0.393701;
      // Meters to feet.
      case Unit.meters:
        return value * 0.3048;
      // Feet to meters.
      case Unit.feet:
        return value * 3.28084;
      // Pounds and ounces to kilograms.
      case Unit.kilograms:
        return value * (unit == Unit.pounds ? 0.453592 : 0.0283495);
      // Kilograms to pounds.
      case Unit.pounds:
        return value * 2.20462;
      // Kilograms to ounces.
      case Unit.ounces:
        return value * 35.274;
      default:
        _log.w("Unsupported conversion for $this");
        return value;
    }
  }

  Unit? get fractionalUnit {
    switch (this) {
      case Unit.feet:
        return Unit.inches;
      case Unit.pounds:
        return Unit.ounces;
      default:
        return null;
    }
  }

  Unit? get mainUnit {
    switch (this) {
      case Unit.inches:
        return Unit.feet;
      case Unit.ounces:
        return Unit.pounds;
      default:
        return null;
    }
  }
}

extension MoonPhases on MoonPhase {
  static Set<MoonPhase> selectable() {
    return _selectable<MoonPhase>(MoonPhase.values, [
      MoonPhase.moon_phase_none,
      MoonPhase.moon_phase_all,
    ]);
  }

  static Set<int> selectableValues() {
    return selectable().map((e) => e.value).toSet();
  }

  static List<PickerPageItem<MoonPhase>> pickerItems(BuildContext context) {
    return _pickerItems(
      context,
      MoonPhases.selectable().toList(),
      [],
      (context, phase) => phase.displayName(context),
      sort: false,
    );
  }

  /// Converts a Visual Crossing moon phase value to a [MoonPhase].
  /// See https://www.visualcrossing.com/resources/documentation/weather-data/weather-data-documentation/.
  static MoonPhase fromDouble(double value) {
    if (value == 0) {
      return MoonPhase.new_;
    }
    if (value < 0.25) {
      return MoonPhase.waxing_crescent;
    } else if (value == 0.25) {
      return MoonPhase.first_quarter;
    } else if (value < 0.5) {
      return MoonPhase.waxing_gibbous;
    } else if (value == 0.5) {
      return MoonPhase.full;
    } else if (value < 0.75) {
      return MoonPhase.waning_gibbous;
    } else if (value == 0.75) {
      return MoonPhase.last_quarter;
    } else if (value <= 1) {
      return MoonPhase.waning_crescent;
    } else {
      return MoonPhase.moon_phase_none;
    }
  }

  static int Function(MoonPhase, MoonPhase) nameComparator(
    BuildContext context,
  ) {
    return (lhs, rhs) => ignoreCaseAlphabeticalComparator(
      lhs.displayName(context),
      rhs.displayName(context),
    );
  }

  String displayName(BuildContext context) {
    switch (this) {
      case MoonPhase.moon_phase_all:
        return L10n.get.app.all;
      case MoonPhase.moon_phase_none:
        return L10n.get.app.none;
      case MoonPhase.new_:
        return L10n.get.app.moonPhaseNew;
      case MoonPhase.waxing_crescent:
        return L10n.get.app.moonPhaseWaxingCrescent;
      case MoonPhase.first_quarter:
        return L10n.get.app.moonPhaseFirstQuarter;
      case MoonPhase.waxing_gibbous:
        return L10n.get.app.moonPhaseWaxingGibbous;
      case MoonPhase.full:
        return L10n.get.app.moonPhaseFull;
      case MoonPhase.waning_gibbous:
        return L10n.get.app.moonPhaseWaningGibbous;
      case MoonPhase.last_quarter:
        return L10n.get.app.moonPhaseLastQuarter;
      case MoonPhase.waning_crescent:
        return L10n.get.app.moonPhaseWaningCrescent;
    }
    throw ArgumentError("Invalid input: $this");
  }

  String chipName(BuildContext context) {
    return L10n.get.app.moonPhaseChip(displayName(context));
  }
}

extension MoonPhaseList on List<MoonPhase> {
  Iterable<int> values() => map((e) => e.value);
}

extension Directions on Direction {
  static Set<Direction> selectable() {
    return _selectable<Direction>(Direction.values, [
      Direction.direction_none,
      Direction.direction_all,
    ]);
  }

  static List<PickerPageItem<Direction>> pickerItems(BuildContext context) {
    return _pickerItems(
      context,
      Directions.selectable().toList(),
      [],
      (context, direction) => direction.displayName(context),
      sort: false,
    );
  }

  static Direction fromDegrees(double degrees) {
    var closest = Direction.north;
    var minDifference = 360.0;

    for (var direction in Directions.selectable()) {
      var diff = (direction.toDegrees() - degrees).abs();
      if (diff < minDifference) {
        minDifference = diff;
        closest = direction;
      }
    }

    // North is at both 0 and 360 degrees. Do the additional 360 degrees check
    // here.
    var diff = 360 - degrees;
    if (diff < minDifference) {
      closest = Direction.north;
    }

    return closest;
  }

  String displayName(BuildContext context) {
    switch (this) {
      case Direction.direction_all:
        return L10n.get.app.all;
      case Direction.direction_none:
        return L10n.get.app.none;
      case Direction.north:
        return L10n.get.app.directionNorth;
      case Direction.north_east:
        return L10n.get.app.directionNorthEast;
      case Direction.east:
        return L10n.get.app.directionEast;
      case Direction.south_east:
        return L10n.get.app.directionSouthEast;
      case Direction.south:
        return L10n.get.app.directionSouth;
      case Direction.south_west:
        return L10n.get.app.directionSouthWest;
      case Direction.west:
        return L10n.get.app.directionWest;
      case Direction.north_west:
        return L10n.get.app.directionNorthWest;
    }
    throw ArgumentError("Invalid input: $this");
  }

  String chipName(BuildContext context) {
    return L10n.get.app.directionWindChip(displayName(context));
  }

  String filterString(BuildContext context) {
    switch (this) {
      case Direction.direction_all:
      case Direction.direction_none:
        return "";
      case Direction.north:
        return L10n.get.app.keywordsNorth;
      case Direction.north_east:
        return L10n.get.app.keywordsNorthEast;
      case Direction.east:
        return L10n.get.app.keywordsEast;
      case Direction.south_east:
        return L10n.get.app.keywordsSouthEast;
      case Direction.south:
        return L10n.get.app.keywordsSouth;
      case Direction.south_west:
        return L10n.get.app.keywordsSouthWest;
      case Direction.west:
        return L10n.get.app.keywordsWest;
      case Direction.north_west:
        return L10n.get.app.keywordsNorthWest;
    }
    throw ArgumentError("Invalid input: $this");
  }

  double toDegrees() {
    switch (this) {
      case Direction.direction_all:
      case Direction.direction_none:
        throw ArgumentError("Invalid input: $this");
      case Direction.north:
        return 0.0;
      case Direction.north_east:
        return 45.0;
      case Direction.east:
        return 90.0;
      case Direction.south_east:
        return 135.0;
      case Direction.south:
        return 180.0;
      case Direction.south_west:
        return 225.0;
      case Direction.west:
        return 270.0;
      case Direction.north_west:
        return 315.0;
    }
    throw ArgumentError("Invalid input: $this");
  }
}

extension Reports on Report {
  String? displayName(BuildContext context) {
    if (id == reportIdCatchSummary) {
      return L10n.get.app.statsPageCatchSummary;
    } else if (id == reportIdSpeciesSummary) {
      return L10n.get.app.statsPageSpeciesSummary;
    } else if (id == reportIdAnglerSummary) {
      return L10n.get.app.statsPageAnglerSummary;
    } else if (id == reportIdBaitSummary) {
      return L10n.get.app.statsPageBaitSummary;
    } else if (id == reportIdBodyOfWaterSummary) {
      return L10n.get.app.statsPageBodyOfWaterSummary;
    } else if (id == reportIdFishingSpotSummary) {
      return L10n.get.app.statsPageFishingSpotSummary;
    } else if (id == reportIdMethodSummary) {
      return L10n.get.app.statsPageMethodSummary;
    } else if (id == reportIdMoonPhaseSummary) {
      return L10n.get.app.statsPageMoonPhaseSummary;
    } else if (id == reportIdPeriodSummary) {
      return L10n.get.app.statsPagePeriodSummary;
    } else if (id == reportIdSeasonSummary) {
      return L10n.get.app.statsPageSeasonSummary;
    } else if (id == reportIdTideTypeSummary) {
      return L10n.get.app.statsPageTideSummary;
    } else if (id == reportIdWaterClaritySummary) {
      return L10n.get.app.statsPageWaterClaritySummary;
    } else if (id == reportIdPersonalBests) {
      return L10n.get.app.statsPagePersonalBests;
    } else if (id == reportIdTripSummary) {
      return L10n.get.app.tripSummaryTitle;
    } else if (id == reportIdGearSummary) {
      return L10n.get.app.statsPageGearSummary;
    } else {
      return null;
    }
  }

  bool get isCustom => hasType();
}

extension SkyConditions on SkyCondition {
  static Set<SkyCondition> selectable() {
    return _selectable<SkyCondition>(SkyCondition.values, [
      SkyCondition.sky_condition_none,
      SkyCondition.sky_condition_all,
    ]);
  }

  static List<PickerPageItem<SkyCondition>> pickerItems(BuildContext context) {
    return _pickerItems(
      context,
      SkyConditions.selectable().toList(),
      [],
      (context, condition) => condition.displayName(context),
    );
  }

  static String displayNameForList(
    BuildContext context,
    List<SkyCondition> conditions,
  ) {
    return conditions.map((c) => c.displayName(context)).join(", ");
  }

  /// Converts a Visual Crossing conditions type to a [SkyCondition].
  /// See https://github.com/visualcrossing/WeatherApi/blob/master/lang/en.txt.
  static Set<SkyCondition> fromTypes(String types) {
    var result = <SkyCondition>{};
    var typeList = types.split(",");

    for (var type in typeList) {
      switch (type.trim()) {
        case "type_1":
        case "type_31":
        case "type_32":
        case "type_33":
        case "type_34":
        case "type_35":
        case "type_36":
          result.add(SkyCondition.snow);
          break;
        case "type_2":
        case "type_3":
        case "type_4":
        case "type_5":
        case "type_6":
          result.add(SkyCondition.drizzle);
          break;
        case "type_7":
        case "type_39":
          result.add(SkyCondition.dust);
          break;
        case "type_8":
        case "type_12":
          result.add(SkyCondition.fog);
          break;
        case "type_9":
        case "type_10":
        case "type_11":
        case "type_13":
        case "type_14":
        case "type_20":
        case "type_21":
        case "type_22":
        case "type_23":
        case "type_24":
        case "type_25":
        case "type_26":
          result.add(SkyCondition.rain);
          break;
        case "type_15":
          result.add(SkyCondition.tornado);
          break;
        case "type_16":
        case "type_40":
          result.add(SkyCondition.hail);
          break;
        case "type_17":
          result.add(SkyCondition.ice);
          break;
        case "type_18":
        case "type_37":
        case "type_38":
          result.add(SkyCondition.storm);
          break;
        case "type_19":
          result.add(SkyCondition.mist);
          break;
        case "type_30":
          result.add(SkyCondition.smoke);
          break;
        case "type_41":
          result.add(SkyCondition.overcast);
          break;
        case "type_27":
        case "type_28":
        case "type_42":
          result.add(SkyCondition.cloudy);
          break;
        case "type_43":
          result.add(SkyCondition.clear);
          break;
        default:
          _log.w("Unknown conditions type: $type");
          break;
      }
    }

    return result;
  }

  String displayName(BuildContext context) {
    switch (this) {
      case SkyCondition.sky_condition_all:
        return L10n.get.app.all;
      case SkyCondition.sky_condition_none:
        return L10n.get.app.none;
      case SkyCondition.snow:
        return L10n.get.app.skyConditionSnow;
      case SkyCondition.drizzle:
        return L10n.get.app.skyConditionDrizzle;
      case SkyCondition.dust:
        return L10n.get.app.skyConditionDust;
      case SkyCondition.fog:
        return L10n.get.app.skyConditionFog;
      case SkyCondition.rain:
        return L10n.get.app.skyConditionRain;
      case SkyCondition.tornado:
        return L10n.get.app.skyConditionTornado;
      case SkyCondition.hail:
        return L10n.get.app.skyConditionHail;
      case SkyCondition.ice:
        return L10n.get.app.skyConditionIce;
      case SkyCondition.storm:
        return L10n.get.app.skyConditionStorm;
      case SkyCondition.mist:
        return L10n.get.app.skyConditionMist;
      case SkyCondition.smoke:
        return L10n.get.app.skyConditionSmoke;
      case SkyCondition.overcast:
        return L10n.get.app.skyConditionOvercast;
      case SkyCondition.cloudy:
        return L10n.get.app.skyConditionCloudy;
      case SkyCondition.clear:
        return L10n.get.app.skyConditionClear;
      case SkyCondition.sunny:
        return L10n.get.app.skyConditionSunny;
    }
    throw ArgumentError("Invalid input: $this");
  }
}

extension TideTypes on TideType {
  static Set<TideType> selectable() {
    return _selectable<TideType>(TideType.values, [
      TideType.tide_type_none,
      TideType.tide_type_all,
    ]);
  }

  static Set<int> selectableValues() {
    return selectable().map((e) => e.value).toSet();
  }

  static List<PickerPageItem<TideType>> pickerItems(BuildContext context) {
    return _pickerItems(
      context,
      TideTypes.selectable().toList(),
      [],
      (context, type) => type.displayName(context),
      sort: false,
    );
  }

  static int Function(TideType, TideType) nameComparator(BuildContext context) {
    return (lhs, rhs) => ignoreCaseAlphabeticalComparator(
      lhs.displayName(context),
      rhs.displayName(context),
    );
  }

  String displayName(BuildContext context) {
    switch (this) {
      case TideType.tide_type_none:
        return L10n.get.app.none;
      case TideType.tide_type_all:
        return L10n.get.app.all;
      case TideType.low:
        return L10n.get.app.tideTypeLow;
      case TideType.outgoing:
        return L10n.get.app.tideTypeOutgoing;
      case TideType.high:
        return L10n.get.app.tideTypeHigh;
      case TideType.slack:
        return L10n.get.app.tideTypeSlack;
      case TideType.incoming:
        return L10n.get.app.tideTypeIncoming;
    }
    throw ArgumentError("Invalid input: $this");
  }

  String chipName(BuildContext context) {
    switch (this) {
      case TideType.tide_type_none:
        return L10n.get.app.none;
      case TideType.tide_type_all:
        return L10n.get.app.all;
      case TideType.low:
        return L10n.get.app.tideLow;
      case TideType.outgoing:
        return L10n.get.app.tideOutgoing;
      case TideType.high:
        return L10n.get.app.tideHigh;
      case TideType.slack:
        return L10n.get.app.tideSlack;
      case TideType.incoming:
        return L10n.get.app.tideIncoming;
    }
    throw ArgumentError("Invalid input: $this");
  }
}

extension TideTypeList on List<TideType> {
  Iterable<int> values() => map((e) => e.value);
}

extension Tides on Tide {
  bool matchesFilter(BuildContext context, String filter) {
    var searchString = currentDisplayValue(context, useChipName: true);
    searchString += extremesDisplayValue(context);

    return isNotEmpty(searchString) &&
        containsTrimmedLowerCase(searchString, filter);
  }

  bool get isValid =>
      hasType() ||
      hasHeight() ||
      hasFirstLowHeight() ||
      hasFirstHighHeight() ||
      hasSecondLowHeight() ||
      hasSecondHighHeight() ||
      daysHeights.isNotEmpty;

  TZDateTime firstLowDateTime(BuildContext context) =>
      TimeManager.get.dateTime(firstLowHeight.timestamp.toInt(), timeZone);

  TZDateTime firstHighDateTime(BuildContext context) =>
      TimeManager.get.dateTime(firstHighHeight.timestamp.toInt(), timeZone);

  TZDateTime secondLowDateTime(BuildContext context) =>
      TimeManager.get.dateTime(secondLowHeight.timestamp.toInt(), timeZone);

  TZDateTime secondHighDateTime(BuildContext context) =>
      TimeManager.get.dateTime(secondHighHeight.timestamp.toInt(), timeZone);

  String currentDisplayValue(BuildContext context, {bool useChipName = false}) {
    var result = "";

    if (hasType()) {
      result += useChipName
          ? type.chipName(context)
          : type.displayName(context);
    }

    if (hasHeight() && height.hasValue() && height.hasTimestamp()) {
      if (hasType()) {
        result += ", ";
      }
      result += height.displayValue(context, timeZone: timeZone);
    }

    return result;
  }

  String lowDisplayValue(BuildContext context, {bool includeLabel = true}) {
    return _highLowDisplayValue(
      context,
      firstHeight: firstLowHeight,
      secondHeight: secondLowHeight,
      labelCallback: L10n.get.app.tideInputLowTimeValue,
      includeLabel: includeLabel,
    );
  }

  String highDisplayValue(BuildContext context, {bool includeLabel = true}) {
    return _highLowDisplayValue(
      context,
      firstHeight: firstHighHeight,
      secondHeight: secondHighHeight,
      labelCallback: L10n.get.app.tideInputHighTimeValue,
      includeLabel: includeLabel,
    );
  }

  String _highLowDisplayValue(
    BuildContext context, {
    required Tide_Height firstHeight,
    required Tide_Height secondHeight,
    required String Function(String) labelCallback,
    bool includeLabel = true,
  }) {
    var result = "";

    var first = firstHeight.displayValue(context, timeZone: timeZone);
    if (first.isNotEmpty) {
      result += includeLabel ? labelCallback(first) : first;
    }

    var second = secondHeight.displayValue(context, timeZone: timeZone);
    if (second.isNotEmpty) {
      result += (result.isEmpty ? "" : ", ") + second;
    }

    return result;
  }

  String extremesDisplayValue(BuildContext context) {
    var low = lowDisplayValue(context);
    var high = highDisplayValue(context);

    if (isEmpty(low) && isEmpty(high)) {
      return "";
    } else if (isEmpty(low)) {
      return high;
    } else if (isEmpty(high)) {
      return low;
    } else {
      return "$low; $high";
    }
  }
}

extension TideHeights on Tide_Height {
  // Industry standard.
  static const displayDecimalPlaces = 3;

  String displayValue(
    BuildContext context, {
    String? timeZone,
    bool includeFraction = true,
    int decimalPlaces = displayDecimalPlaces,
  }) {
    String valueString = "";
    String timeString = hasTimestamp()
        ? formatTimeMillis(context, timestamp, timeZone)
        : "";

    if (hasValue()) {
      var measurement = MultiMeasurement(
        system: MeasurementSystem.metric,
        mainValue: Measurement(unit: Unit.meters, value: value),
      );

      var mainUnit = MultiMeasurementInputSpec.tideHeight(context).mainUnit;
      if (mainUnit != null) {
        measurement = measurement.convertToSystem(
          UserPreferenceManager.get.tideHeightSystem,
          mainUnit,
        );
      }

      valueString = measurement.displayValue(
        context,
        includeFraction: includeFraction,
        mainDecimalPlaces: decimalPlaces,
      );
    }

    if (isNotEmpty(valueString) && isNotEmpty(timeString)) {
      return L10n.get.app.tideTimeAndHeight(valueString, timeString);
    } else if (isNotEmpty(valueString)) {
      return valueString;
    } else {
      return timeString;
    }
  }
}

extension Trips on Trip {
  int get duration => endTimestamp.toInt() - startTimestamp.toInt();

  TZDateTime startDateTime(BuildContext context) =>
      TimeManager.get.dateTime(startTimestamp.toInt(), timeZone);

  TZDateTime endDateTime(BuildContext context) =>
      TimeManager.get.dateTime(endTimestamp.toInt(), timeZone);

  String elapsedDisplayValue(BuildContext context) {
    var startDateTime = this.startDateTime(context);
    var endDateTime = this.endDateTime(context);

    if (isSameDate(startDateTime, endDateTime)) {
      // A midnight start and end means the trip spans the whole day, so
      // times are excluded.
      if (startDateTime.isMidnight && endDateTime.isMidnight) {
        return formatDateAsRecentOrdinal(startDateTime);
      }

      if (!startDateTime.isMidnight && !endDateTime.isMidnight) {
        return formatSameDayDateTimeRange(context, startDateTime, endDateTime);
      }
    }

    var startStr = formatDateTime(
      context,
      startDateTime,
      excludeMidnight: true,
      ordinal: true,
    );

    var endStr = formatDateTime(
      context,
      endDateTime,
      excludeMidnight: true,
      ordinal: true,
    );

    return L10n.get.lib.dateRangeFormat(startStr, endStr);
  }

  /// Increments the value of [entityId] in [perEntity] by [catchQuantity]. If
  /// [entityId] does not exist in [perEntity], a new [Trip_CatchesPerEntity]
  /// is added.
  static void incCatchesPerEntity(
    List<Trip_CatchesPerEntity> perEntity,
    Id entityId,
    Catch cat,
  ) {
    if (Ids.isNotValid(entityId)) {
      return;
    }

    var existing = perEntity.firstWhereOrNull((e) => e.entityId == entityId);

    if (existing == null) {
      perEntity.add(
        Trip_CatchesPerEntity(entityId: entityId, value: catchQuantity(cat)),
      );
    } else {
      existing.value += catchQuantity(cat);
    }
  }

  void incCatchesPerAngler(Catch cat) =>
      incCatchesPerEntity(catchesPerAngler, cat.anglerId, cat);

  void incCatchesPerFishingSpot(Catch cat) =>
      incCatchesPerEntity(catchesPerFishingSpot, cat.fishingSpotId, cat);

  void incCatchesPerSpecies(Catch cat) {
    for (var speciesId in cat.speciesIds) {
      incCatchesPerEntity(catchesPerSpecies, speciesId, cat);
    }
  }

  /// Increments the values of a catch's baits in [perBait] by [catchQuantity].
  /// If the bait does not exist in [perBait], a new [Trip_CatchesPerBait] is
  /// added.
  static void incCatchesPerBait(List<Trip_CatchesPerBait> perBait, Catch cat) {
    if (cat.baits.isEmpty) {
      return;
    }

    for (var attachment in cat.baits) {
      var existing = perBait.firstWhereOrNull(
        (e) => e.attachment == attachment,
      );

      if (existing == null) {
        perBait.add(
          Trip_CatchesPerBait(
            attachment: attachment,
            value: catchQuantity(cat),
          ),
        );
      } else {
        existing.value += catchQuantity(cat);
      }
    }
  }
}

extension GpsTrails on GpsTrail {
  bool get isFinished => hasStartTimestamp() && hasEndTimestamp();

  bool get isInProgress => !hasEndTimestamp();

  LatLngBounds? get latLngBounds =>
      LatLngBoundsExt.fromLatLngs(points.map((e) => e.latLng));

  LatLng? get center => latLngBounds?.center;

  String displayTimestamp(BuildContext context) =>
      formatTimestamp(context, startTimestamp.toInt(), timeZone);

  String startDisplayValue(BuildContext context) =>
      formatTimestamp(context, startTimestamp.toInt(), timeZone);

  String? elapsedDisplayValue(BuildContext context) {
    if (!isFinished) {
      return null;
    }

    var startDateTime = TimeManager.get.dateTime(
      startTimestamp.toInt(),
      timeZone,
    );
    var endDateTime = TimeManager.get.dateTime(endTimestamp.toInt(), timeZone);
    if (isSameDate(startDateTime, endDateTime)) {
      return formatSameDayDateTimeRange(context, startDateTime, endDateTime);
    }

    return L10n.get.lib.dateRangeFormat(
      formatDateTime(context, startDateTime, ordinal: true),
      formatDateTime(context, endDateTime, ordinal: true),
    );
  }
}

extension GpsTrailPoints on GpsTrailPoint {
  LatLng get latLng => LatLng(lat: lat, lng: lng);
}

extension RodActions on RodAction {
  static List<PickerPageItem<RodAction>> pickerItems(BuildContext context) {
    return _pickerItems(
      context,
      RodAction.values,
      [RodAction.rod_action_none, RodAction.rod_action_all],
      (context, action) => action.displayName(context),
      sort: false,
    );
  }

  String displayName(BuildContext context) {
    switch (this) {
      case RodAction.rod_action_all:
        return L10n.get.app.all;
      case RodAction.rod_action_none:
        return L10n.get.app.none;
      case RodAction.fast:
        return L10n.get.app.gearActionFast;
      case RodAction.moderate:
        return L10n.get.app.gearActionModerate;
      case RodAction.moderate_fast:
        return L10n.get.app.gearActionModerateFast;
      case RodAction.slow:
        return L10n.get.app.gearActionSlow;
      case RodAction.x_fast:
        return L10n.get.app.gearActionXFast;
    }
    throw ArgumentError("Invalid input: $this");
  }
}

extension RodPowers on RodPower {
  static List<PickerPageItem<RodPower>> pickerItems(BuildContext context) {
    return _pickerItems(
      context,
      RodPower.values,
      [RodPower.rod_power_none, RodPower.rod_power_all],
      (context, power) => power.displayName(context),
      sort: false,
    );
  }

  String displayName(BuildContext context) {
    switch (this) {
      case RodPower.rod_power_all:
        return L10n.get.app.all;
      case RodPower.rod_power_none:
        return L10n.get.app.none;
      case RodPower.heavy:
        return L10n.get.app.gearPowerHeavy;
      case RodPower.light:
        return L10n.get.app.gearPowerLight;
      case RodPower.medium:
        return L10n.get.app.gearPowerMedium;
      case RodPower.medium_heavy:
        return L10n.get.app.gearPowerMediumHeavy;
      case RodPower.medium_light:
        return L10n.get.app.gearPowerMediumLight;
      case RodPower.ultralight:
        return L10n.get.app.gearPowerUltralight;
      case RodPower.x_heavy:
        return L10n.get.app.gearPowerXHeavy;
      case RodPower.xx_heavy:
        return L10n.get.app.gearPowerXxHeavy;
      case RodPower.xxx_heavy:
        return L10n.get.app.gearPowerXxxHeavy;
    }
    throw ArgumentError("Invalid input: $this");
  }
}

extension Symbols on Symbol {
  static const _mapPinSize = 1.25;
  static const _sizeDirectionArrow = 0.75;

  static Symbol fromFishingSpot(
    FishingSpot fishingSpot, {
    bool isActive = false,
  }) {
    return Symbol(
      options: SymbolOptions(
        pin: isActive ? .active : .inactive,
        iconSize: _mapPinSize,
        latLng: fishingSpot.latLng,
      ),
      metadata: SymbolMetadata(fishingSpot: fishingSpot),
    );
  }

  static Symbol fromGpsTrailPoint(GpsTrailPoint point) {
    return Symbol(
      options: SymbolOptions(
        pin: .direction_arrow,
        iconRotate: point.heading,
        iconSize: _sizeDirectionArrow,
        latLng: point.latLng,
      ),
    );
  }

  FishingSpot? get fishingSpot =>
      metadata.hasFishingSpot() ? metadata.fishingSpot : null;

  LatLng get latLng => options.latLng;
}

extension LatLngs on LatLng {
  static LatLng get zero => LatLng(lat: 0, lng: 0);

  bool get isValid => lat != 0 && lng != 0;

  String get latitudeString => formatCoordinate(lat);

  String get longitudeString => formatCoordinate(lng);

  /// Returns true if this and the give LatLng are considered the same
  /// physical location (within ~11 cm).
  bool isSameLocation(LatLng? other) =>
      other != null &&
      (other.lat - lat).abs() < 1e-6 &&
      (other.lng - lng).abs() < 1e-6;

  /// Returns an approximate distance, in meters, to [other].
  double distanceTo(LatLng other) {
    var latDistance = (lat - other.lat).abs() * metersPerDegree;
    var lngDistance = (lng - other.lng).abs() * metersPerDegree;
    return math.sqrt(math.pow(latDistance, 2) + math.pow(lngDistance, 2));
  }

  GpsTrailPoint toGpsTrailPoint(int timestamp) {
    return GpsTrailPoint(
      timestamp: Int64(timestamp),
      lat: lat,
      lng: lng,
      heading: hasHeading() ? heading : null,
    );
  }
}

extension LatLngBoundsExt on LatLngBounds {
  /// Returns the smallest bounds that includes all [latLngs], or null if
  /// [latLngs] is empty.
  static LatLngBounds? fromLatLngs(Iterable<LatLng> latLngs) {
    if (latLngs.isEmpty) {
      return null;
    }

    var mostWestLat = latLngs.first.lat;
    var mostEastLat = latLngs.first.lat;
    var mostNorthLng = latLngs.first.lng;
    var mostSouthLng = latLngs.first.lng;

    for (var latLng in latLngs) {
      var lat = latLng.lat;
      var lng = latLng.lng;

      if (lat < mostWestLat) {
        mostWestLat = lat;
      }

      if (lat > mostEastLat) {
        mostEastLat = lat;
      }

      if (lng < mostSouthLng) {
        mostSouthLng = lng;
      }

      if (lng > mostNorthLng) {
        mostNorthLng = lng;
      }
    }

    return LatLngBounds(
      southwest: LatLng(lat: mostWestLat, lng: mostSouthLng),
      northeast: LatLng(lat: mostEastLat, lng: mostNorthLng),
    );
  }

  LatLng get center => LatLng(
    lat: southwest.lat + (southwest.lat - northeast.lat).abs() / 2,
    lng: southwest.lng + (southwest.lng - northeast.lng).abs() / 2,
  );

  LatLngBounds grow(double byMeters) {
    var offset = byMeters / metersPerDegree;
    return LatLngBounds(
      northeast: LatLng(
        lat: northeast.lat + offset,
        lng: northeast.lng + offset,
      ),
      southwest: LatLng(
        lat: southwest.lat - offset,
        lng: southwest.lng - offset,
      ),
    );
  }

  bool contains(LatLng latLng) {
    return latLng.lat <= northeast.lat &&
        latLng.lat >= southwest.lat &&
        latLng.lng <= northeast.lng &&
        latLng.lng >= southwest.lng;
  }
}
