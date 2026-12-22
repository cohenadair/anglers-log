import 'dart:async';
import 'dart:io';

import 'package:adair_flutter_lib/managers/time_manager.dart';
import 'package:adair_flutter_lib/utils/date_time.dart';
import 'package:adair_flutter_lib/utils/log.dart';
import 'package:adair_flutter_lib/widgets/input_controller.dart' as lib;
import 'package:material_ui/material_ui.dart';
import 'package:mobile/pages/image_picker_page.dart';
import 'package:mobile/widgets/multi_measurement_input.dart';
import 'package:quiver/strings.dart';
import 'package:timezone/timezone.dart';

import '../model/gen/anglers_log.pb.dart';
import '../utils/number_utils.dart';
import '../utils/protobuf_utils.dart';

export 'package:adair_flutter_lib/widgets/input_controller.dart'
    hide NumberInputController;

/// Anglers' Log extension of [lib.NumberInputController] that adds
/// [selectedUnit] and locale-aware [doubleValue] formatting.
class NumberInputController extends lib.NumberInputController {
  /// Set when a user selects a unit from a
  /// [MultiMeasurementInputSpec.availableUnits] dropdown.
  Unit? selectedUnit;

  NumberInputController({super.editingController, super.validator});

  @override
  set doubleValue(double? value) => super.value = value?.displayValue();
}

/// An [InputController] subclass for a [Set], where the value of the controller
/// cannot be null. Instead of null, an empty [Set] is used.
class SetInputController<T> extends lib.InputController<Set<T>> {
  final _log = Log("SetInputController<${T.runtimeType}>");

  @override
  Set<T> get value => super.value ?? {};

  @override
  set value(Set<T>? newValue) => super.value = newValue ?? {};

  @override
  bool get hasValue {
    _log.w("hasValue will always return true; did you mean to call isEmpty?");
    return super.hasValue;
  }

  bool get isEmpty => value.isEmpty;

  bool get isNotEmpty => value.isNotEmpty;

  void addAll(Iterable<T> items) => value = Set.of(value)..addAll(items);

  void remove(T item) => value = Set.of(value)..remove(item);
}

/// An [InputController] subclass for a [List], where the value of the
/// controller cannot be null. Instead of null, an empty [List] is used.
class ListInputController<T> extends lib.InputController<List<T>> {
  final _log = Log("ListInputController<${T.runtimeType}>");

  ListInputController({super.value}) {
    assert(
      !(T == PickedImage) || this is ImagesInputController,
      "Use ImagesInputController instead",
    );
  }

  @override
  List<T> get value => super.value ?? [];

  @override
  set value(List<T>? newValue) => super.value = newValue ?? [];

  @override
  bool get hasValue {
    _log.w(
      "hasValue will always return true; did you mean to use value.isEmpty?",
    );
    return super.hasValue;
  }

  void addAll(Iterable<T> items) => value = List.of(value)..addAll(items);

  void remove(T item) => value = List.of(value)..remove(item);
}

class ImagesInputController extends SetInputController<PickedImage> {
  List<File> get originalFiles => value
      .where((img) => img.originalFile != null)
      .map((img) => img.originalFile!)
      .toList();
}

class ImageInputController extends lib.InputController<PickedImage> {
  ImageInputController();

  File? get imageFile => hasValue ? value!.originalFile : null;
}

/// An [InputController] subclass for a [bool], where the value of the
/// controller cannot be null. Instead of null, false is used.
class BoolInputController extends lib.InputController<bool> {
  @override
  bool get value => super.value ?? false;

  @override
  set value(bool? newValue) => super.value = newValue ?? false;
}

class IdInputController extends lib.InputController<Id> {
  @override
  set value(Id? newValue) {
    // An ID with an empty uuid is invalid. This can happen by accessing a
    // Google Protobuf Id property that isn't set (i.e. the protobufObj.has*()
    // method returns false).
    //
    // For convenience, and to avoid accidental errors, anytime we see an
    // invalid ID, we'll set the value to null.
    if (newValue != null && isEmpty(newValue.uuid)) {
      super.value = null;
    } else {
      super.value = newValue;
    }
  }
}

/// A controller for picking a date and time. Both the [date] and [time] fields
/// default to null. For a controller that defaults to the current date and
/// time, see [CurrentDateTimeInputController].
class DateTimeInputController extends lib.InputController<TZDateTime?> {
  final BuildContext context;

  TZDateTime? _date;
  TimeOfDay? _time;

  DateTimeInputController(this.context, {TZDateTime? value}) {
    this.value = value;
  }

  /// The date component of the controller. Defaults to null.
  TZDateTime? get date => _date;

  set date(TZDateTime? date) => _update(date, _time);

  /// The time component of the controller. Defaults to null.
  TimeOfDay? get time => _time;

  set time(TimeOfDay? time) => _update(_date, time);

  /// Sets the time zone of the controller. If [date] is null, this method
  /// does nothing.
  set timeZone(String timeZone) {
    var date = this.date;
    if (date == null) {
      return;
    }
    this.date = dateTimeToDayAccuracy(date, timeZone);
  }

  bool get isMidnight =>
      time == null ? false : (time!.hour == 0 && time!.minute == 0);

  @override
  TZDateTime? get value => combine(date, time);

  @override
  set value(TZDateTime? dateTime) {
    if (dateTime == null) {
      _update(null, null);
    } else {
      _update(
        dateTimeToDayAccuracy(dateTime, dateTime.locationName),
        TimeOfDay.fromDateTime(dateTime),
      );
    }
  }

  @override
  bool get hasValue => value != null;

  int? get timestamp => value?.millisecondsSinceEpoch;

  /// Sets the date and time together, so listeners are notified once.
  void _update(TZDateTime? date, TimeOfDay? time) {
    if (date == _date && time == _time) {
      return;
    }
    _date = date;
    _time = time;
    notifyListeners();
  }
}

/// A [DateTimeInputController] that defaults to the current date and time.
class CurrentDateTimeInputController extends DateTimeInputController {
  CurrentDateTimeInputController(super.context)
    : super(value: TimeManager.get.currentDateTime);

  @override
  TZDateTime get date => super.date!;

  @override
  TimeOfDay get time => super.time!;

  @override
  TZDateTime get value => super.value!;

  @override
  int get timestamp => super.timestamp!;
}

class TimeZoneInputController extends lib.InputController<String> {
  final BuildContext context;

  TimeZoneInputController(this.context);

  /// If the current value is empty, always returns the current time zone.
  @override
  String get value => isEmpty(super.value)
      ? TimeManager.get.currentLocation.name
      : super.value!;
}

class NumberFilterInputController extends lib.InputController<NumberFilter> {
  /// Returns true if a numerical value in [NumberFilter] is set.
  /// [value] may be non-null if the [MeasurementSystem] was updated, but values
  /// weren't actually set.
  bool get isSet => hasValue && value!.isSet;

  /// Returns true if this controller's value should be added to a [Report]
  /// object. A value should be added if it is set and the number boundary isn't
  /// "any".
  bool get shouldAddToReport =>
      isSet && value!.boundary != NumberBoundary.number_boundary_any;
}

class MultiMeasurementInputController
    extends lib.InputController<MultiMeasurement> {
  static const _log = Log("MultiMeasurementInputController");

  final BuildContext context;
  final NumberInputController mainController;
  final NumberInputController fractionController;
  final MultiMeasurementInputSpec spec;

  // Values that override the controller's MultiMeasurementInputSpec. These
  // values will be non-null when the controller's value is explicitly set, such
  // as when editing an entity.
  MeasurementSystem? _systemOverride;
  Unit? _mainUnitOverride;
  Unit? _fractionUnitOverride;

  late StreamSubscription<void> preferenceSubscription;

  MultiMeasurementInputController({
    required this.context,
    required this.spec,
    NumberInputController? mainController,
    NumberInputController? fractionController,
  }) : mainController = mainController ?? NumberInputController(),
       fractionController = fractionController ?? NumberInputController();

  @override
  bool get hasValue {
    _log.w("hasValue will always return true. Do you mean to call isSet?");
    return super.hasValue;
  }

  @override
  set value(MultiMeasurement? newValue) {
    if (newValue == null) {
      mainController.clear();
      fractionController.clear();
      super.value = null;
    } else {
      if (newValue.hasSystem()) {
        _systemOverride = newValue.system;
      }

      mainController.doubleValue = newValue.mainValue.hasValue()
          ? newValue.mainValue.value
          : null;
      if (newValue.mainValue.hasUnit()) {
        _mainUnitOverride = newValue.mainValue.unit;
      }

      fractionController.doubleValue = newValue.fractionValue.hasValue()
          ? newValue.fractionValue.value
          : null;
      _fractionUnitOverride = newValue.fractionValue.hasUnit()
          ? newValue.fractionValue.unit
          : null;

      _round();
      super.value = value;
    }
  }

  @override
  MultiMeasurement get value {
    var result = MultiMeasurement(system: system);

    if (mainController.hasDoubleValue) {
      result.mainValue = Measurement(
        unit: _mainUnit,
        value: mainController.doubleValue,
      );
    }

    // Only record fraction values if the system is imperial whole.
    if (result.system == MeasurementSystem.imperial_whole &&
        fractionController.hasDoubleValue) {
      var measurement = Measurement(value: fractionController.doubleValue);

      if (_fractionUnit != null) {
        measurement.unit = _fractionUnit!;
      } else if (!result.hasMainValue()) {
        // Inch fractions don't have their own unit; they're a fraction of the
        // main value. Without a main value, the main unit would be lost, so
        // it's set explicitly.
        result.mainValue = Measurement(unit: _mainUnit);
      }

      result.fractionValue = measurement;
    }

    return result;
  }

  MeasurementSystem get system => _system;

  /// Returns true if a numerical value in [value] is set to a non-null value.
  bool get isSet => value.isSet;

  /// Rounds values to a reasonable value for displaying to the user.
  void _round() {
    mainController.value = mainController.doubleValue?.displayValue(
      decimalPlaces: spec.mainValueDecimalPlaces?.call(context),
    );

    // Round to whole number if using imperial_whole system.
    if (mainController.hasDoubleValue &&
        _system == MeasurementSystem.imperial_whole) {
      mainController.value = mainController.doubleValue?.round().toString();
    }

    // Round all fractional values whose main unit is not inches. Inch fraction
    // values are stored as decimals.
    //
    // Only round values if a value exists, otherwise the value will be set to
    // 0.0, which is not what we want; we want users to explicitly enter
    // values.
    //
    // Note that fractionController should never have an imperial_decimal
    // unit. Instead, mainController should be used with imperial_decimal.
    if (_fractionUnit != null &&
        _mainUnit != Unit.inches &&
        fractionController.hasValue) {
      fractionController.value = fractionController.doubleValue
          ?.round()
          .toString();
    }
  }

  MeasurementSystem get _system =>
      _systemOverride ??
      spec.system?.call(context) ??
      MeasurementSystem.imperial_whole;

  Unit get _mainUnit {
    var unit = _system.isMetric
        ? spec.metricUnit?.call(context)
        : spec.imperialUnit?.call(context);
    return mainController.selectedUnit ??
        _mainUnitOverride ??
        unit ??
        spec.availableUnits.first;
  }

  Unit? get _fractionUnit => _fractionUnitOverride ?? spec.fractionUnit;
}
