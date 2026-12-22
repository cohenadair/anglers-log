import 'dart:async';
import 'dart:io';

import 'package:adair_flutter_lib/adair_flutter_lib_app_config.dart';
import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/managers/subscription_manager.dart';
import 'package:adair_flutter_lib/res/dimen.dart';
import 'package:adair_flutter_lib/utils/log.dart';
import 'package:adair_flutter_lib/utils/page.dart';
import 'package:adair_flutter_lib/utils/snack_bar.dart';
import 'package:adair_flutter_lib/widgets/animated_visibility.dart';
import 'package:adair_flutter_lib/wrappers/io_wrapper.dart';
import 'package:collection/collection.dart' show IterableExtension;
import 'package:material_ui/material_ui.dart';
import 'package:mobile/gps_trail_manager.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/map/map_type.dart';
import 'package:mobile/map/map_utils.dart';
import 'package:mobile/map/mapbox_style.dart';
import 'package:mobile/map/symbol_trail.dart';
import 'package:mobile/pages/anglers_log_pro_page.dart';
import 'package:mobile/pages/gps_trail_page.dart';
import 'package:mobile/user_preference_manager.dart';
import 'package:mobile/utils/collection_utils.dart';
import 'package:mobile/utils/permission_utils.dart';
import 'package:mobile/widgets/our_bottom_sheet.dart';
import 'package:quiver/strings.dart';

import '../entity_manager.dart';
import '../fishing_spot_manager.dart';
import '../location_monitor.dart';
import '../map/map_controller.dart';
import '../model/gen/anglers_log.pb.dart';
import '../pages/fishing_spot_list_page.dart';
import '../utils/protobuf_utils.dart';
import '../widgets/button.dart';
import '../widgets/our_search_bar.dart';
import '../widgets/widget.dart';
import 'bottom_sheet_picker.dart';
import 'default_mapbox_map.dart';
import 'fishing_spot_details.dart';
import 'input_controller.dart';
import 'map_attribution.dart';
import 'map_target.dart';
import 'slide_up_transition.dart';

/// A map widget that listens and responds to [FishingSpot] changes. This widget
/// should be used for displaying all fishing spots and/or picking a fishing spot.
///
/// See:
///  - [StaticFishingSpotMap]
///  - [EditCoordinatesPage]
///  - [DefaultMapboxMap]
class FishingSpotMap extends StatefulWidget {
  /// When non-null, sets up the map as an input picker.
  late final FishingSpotMapPickerSettings? pickerSettings;

  final bool showSearchBar;
  final bool showMyLocationButton;
  final bool showZoomExtentsButton;
  final bool showMapTypeButton;

  /// Regardless of this value, the GPS trail button is hidden if a new fishing
  /// spot is being picked (i.e. [pickerSettings] is not null).
  final bool showGpsTrailButton;

  final bool showFishingSpotActionButtons;

  /// Widgets placed in the map's stack, between the actual map, and the search
  /// bar and floating action buttons. This is used as an easy way to show
  /// the [HelpTooltip] above all widgets.
  late final List<Widget> children;

  /// When true, the map is placed inside a [Scaffold].
  final bool isPage;

  // ignore: prefer_const_constructors_in_immutables
  FishingSpotMap({
    this.pickerSettings,
    this.showSearchBar = true,
    this.showMyLocationButton = true,
    this.showZoomExtentsButton = true,
    this.showMapTypeButton = true,
    this.showGpsTrailButton = false,
    this.showFishingSpotActionButtons = true,
    this.children = const [],
    this.isPage = true,
  });

  /// A fishing spot page, with [fishingSpot] already selected.
  FishingSpotMap.selected(FishingSpot fishingSpot)
    : pickerSettings = FishingSpotMapPickerSettings._static(fishingSpot),
      showSearchBar = false,
      showMyLocationButton = true,
      showZoomExtentsButton = false,
      showMapTypeButton = true,
      showGpsTrailButton = false,
      showFishingSpotActionButtons = true,
      children = [
        const SafeArea(child: FloatingButton.back(padding: insetsDefault)),
      ],
      isPage = true;

  @override
  FishingSpotMapState createState() => FishingSpotMapState();
}

class FishingSpotMapState extends State<FishingSpotMap> {
  static const _log = Log("FishingSpotMap");

  final _fishingSpotKey = GlobalKey();
  final _isTargetShowingNotifier = ValueNotifier<bool>(false);
  final _isMapControllerSetNotifier = ValueNotifier<bool>(false);

  MapController? _mapController;
  late MapType _mapType;
  late StreamSubscription<EntityEvent<GpsTrail>> _gpsTrailManagerSub;
  late StreamSubscription<String> _userPreferenceSub;

  Symbol? _activeSymbol;
  SymbolTrail? _activeTrail;

  // Tracks an in-flight _updateSymbols call, if any, so a concurrent
  // on-demand symbol add (see _selectFishingSpot) can wait for it instead of
  // racing it and adding a duplicate symbol for the same fishing spot.
  Future<void>? _symbolSyncFuture;

  // The map can report several idle events in quick succession (see
  // _onMapIdle), each triggering _updateDroppedPin before the previous update
  // finishes. Overlapping calls are coalesced into the in-flight update,
  // which re-runs once so the pin ends at the camera's final position.
  Future<void>? _droppedPinUpdateFuture;
  bool _needsDroppedPinUpdate = false;

  // Serializes _dropPin calls. Overlapping drops would each add a symbol
  // before the previous dropped pin is removed, leaving duplicate pins on
  // the map. Never completes with an error, so one failed drop doesn't block
  // later ones.
  Future<void> _dropPinQueue = Future.value();

  bool _myLocationEnabled = true;
  bool _didAddFishingSpot = false;

  // Displayed while dismissing the fishing spot container.
  FishingSpot? _oldFishingSpot;

  // Used to display old data during animations and async operations.
  bool _isDismissingFishingSpot = false;

  FishingSpotManager get _fishingSpotManager => FishingSpotManager.get;

  GpsTrailManager get _gpsTrailManager => GpsTrailManager.get;

  LocationMonitor get _locationMonitor => LocationMonitor.get;

  FishingSpotMapPickerSettings? get _pickerSettings => widget.pickerSettings;

  bool get _hasActiveSymbol => _activeSymbol != null;

  bool get _hasActiveDroppedPin => _hasActiveSymbol && _isDroppedPin;

  bool get _isPicking => _pickerSettings != null;

  // Before _activeSymbol is populated asynchronously (see _syncSymbols),
  // fall back to the picker's known initial spot so a freshly-opened map for
  // an existing (but unnamed) fishing spot doesn't briefly flash as "new".
  bool get _isDroppedPin => !_fishingSpotManager.entityExists(
    _activeFishingSpot?.id ?? _pickerSettings?.controller.value?.id,
  );

  bool get _hasActiveFishingSpot => _activeFishingSpot != null;

  FishingSpot? get _activeFishingSpot => _activeSymbol?.fishingSpot;

  @override
  void initState() {
    super.initState();

    _myLocationEnabled = _locationMonitor.currentLatLng != null;
    _gpsTrailManagerSub = _gpsTrailManager.stream.listen(_updateGpsTrail);
    _userPreferenceSub = UserPreferenceManager.get.stream.listen(
      _onUserPreferenceUpdate,
    );

    // Refresh state so Mapbox attribution padding is updated. This needs to be
    // done after the fishing spot widget is rendered.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      setState(() {});
      _updateAttributionMargin();
    });
  }

  @override
  void didUpdateWidget(FishingSpotMap oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Required for updating static maps; for example, when a new fishing spot
    // is picked for a catch, and then that catch is saved.
    if (oldWidget.pickerSettings?.controller.value !=
        _pickerSettings?.controller.value) {
      _updateSymbols(selectedFishingSpot: _pickerSettings?.controller.value);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _mapType = MapType.of(context);
  }

  @override
  void dispose() {
    _mapController?.removeOnSymbolTapped(_onSymbolTapped);
    _mapController?.onMapMoveCallback = null;
    _gpsTrailManagerSub.cancel();
    _userPreferenceSub.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var map = EntityListenerBuilder(
      managers: [_fishingSpotManager],
      changesUpdatesState: false,
      onAnyChange: () =>
          _updateSymbols(selectedFishingSpot: _activeFishingSpot),
      builder: (context) {
        var stack = Stack(
          children: [
            _buildMap(),
            ...widget.children,
            _buildNewFishingSpotTarget(),
            _buildNoSelectionMapAttribution(),
            _buildFishingSpot(),
            SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _buildSearchBar(),
                  _buildMapStyleButton(),
                  _buildCurrentLocationButton(),
                  _buildZoomExtentsButton(),
                  _buildGpsTrailButton(),
                  _buildAddButton(),
                ],
              ),
            ),
          ],
        );

        return widget.isPage ? Scaffold(body: stack) : stack;
      },
    );

    // WillPopScope overrides the default "swipe to go back" behavior on iOS.
    // Only allow this behavior when we're not showing a static map.
    return WillPopScope(
      onWillPop: () {
        _pickerSettings?.controller.value = _activeSymbol?.fishingSpot;
        return Future.value(true);
      },
      child: map,
    );
  }

  Widget _buildMap() {
    return DefaultMapboxMap(
      isMyLocationEnabled: _myLocationEnabled,
      style: _mapType.mapboxUrl,
      startPosition:
          _activeFishingSpot?.latLng ??
          _pickerSettings?.controller.value?.latLng,
      onMapCreated: (controller) {
        _mapController = controller;
        _mapController?.onMapMoveCallback = _updateTarget;
        _isMapControllerSetNotifier.value = true;
        _setupMap();
      },
      onMapIdle: (_) => _onMapIdle(),
    );
  }

  Widget _buildSearchBar() {
    if (!widget.showSearchBar) {
      // Row so it extends across the page.
      return const Row(children: [SizedBox()]);
    }

    String? name;
    if (_hasActiveFishingSpot) {
      if (_fishingSpotManager.entityExists(_activeFishingSpot!.id)) {
        // Showing active fishing spot.
        name = _fishingSpotManager.displayName(
          context,
          _activeFishingSpot!,
          includeLatLngLabels: false,
        );
      } else {
        // A pin was dropped.
        name = L10n.get.app.mapPageDroppedPin;
      }
    }

    Widget? leading;
    Widget? trailing;
    if (_isPicking) {
      if (_pickerSettings!.onNext == null) {
        trailing = _buildClearButton(name, () {
          _pickerSettings!.controller.clear();
          _selectFishingSpot(null, dismissIfNull: true);
        });
      } else {
        trailing = Padding(
          padding: insetsRightSmall,
          child: Row(
            children: [
              _buildPickerActionButton(L10n.get.app.skip, null),
              _buildPickerActionButton(L10n.get.app.next, _activeFishingSpot),
            ],
          ),
        );
      }
      leading = const BackButton();
    } else {
      trailing = _buildClearButton(
        name,
        () => _selectFishingSpot(null, dismissIfNull: true),
      );
    }

    return OurSearchBar(
      leading: leading,
      trailing: trailing,
      text: isEmpty(name) ? null : name,
      hint: L10n.get.app.mapPageSearchHint,
      margin: EdgeInsets.only(
        // iOS "safe area" includes some padding, so keep the additional padding
        // small.
        top: Platform.isAndroid ? paddingDefault : paddingSmall,
        left: paddingDefault,
        right: paddingDefault,
      ),
      delegate: ButtonSearchBarDelegate(() {
        present(
          context,
          FishingSpotListPage(
            pickerSettings: FishingSpotListPagePickerSettings.single(
              onPicked: (context, fishingSpot) {
                _selectFishingSpot(fishingSpot);
                return true;
              },
              initialValue: _activeFishingSpot,
            ),
          ),
        );
      }),
    );
  }

  Widget _buildClearButton(String? fishingSpotName, VoidCallback onPressed) {
    return AnimatedVisibility(
      isVisible: isNotEmpty(fishingSpotName),
      child: IconButton(icon: const Icon(Icons.clear), onPressed: onPressed),
    );
  }

  Widget _buildPickerActionButton(String label, FishingSpot? pickedSpot) {
    return ActionButton(
      condensed: true,
      text: label,
      textColor: AdairFlutterLibAppConfig.get.colorAppTheme,
      onPressed: () {
        _pickerSettings!.controller.value = pickedSpot;
        _pickerSettings!.onNext!.call();
      },
    );
  }

  Widget _buildMapStyleButton() {
    if (!widget.showMapTypeButton) {
      return const SizedBox();
    }

    return FloatingButton.icon(
      icon: Icons.layers,
      tooltip: L10n.get.app.mapPageMapTypeTooltip,
      onPressed: () {
        showOurBottomSheet(
          context,
          (context) => BottomSheetPicker<MapType>(
            currentValue: _mapType,
            items: {
              L10n.get.app.mapPageMapTypeLight: MapType.light,
              L10n.get.app.mapPageMapTypeDark: MapType.dark,
              L10n.get.app.mapPageMapTypeSatellite: MapType.satellite,
            },
            onPicked: (newType) {
              if (newType == _mapType) {
                return;
              }
              setState(() {
                _mapType = newType ?? MapType.of(context);
                _mapController?.setMapType(_mapType);
                UserPreferenceManager.get.setMapType(_mapType.id);
              });
            },
          ),
        );
      },
    );
  }

  Widget _buildCurrentLocationButton() {
    if (!widget.showMyLocationButton) {
      return const SizedBox();
    }

    return FloatingButton.icon(
      padding: const EdgeInsets.only(
        left: paddingDefault,
        right: paddingDefault,
        bottom: paddingDefault,
      ),
      tooltip: L10n.get.app.mapPageMyLocationTooltip,
      icon: Icons.my_location,
      onPressed: () async {
        var isGranted = await requestLocationPermissionIfNeeded(
          context,
          requestAlways: false,
        );
        if (!isGranted || !mounted) {
          return;
        }

        var currentLocation = _locationMonitor.currentLatLng;
        if (currentLocation == null) {
          showErrorSnackBar(context, L10n.get.app.mapPageErrorGettingLocation);
        } else {
          setState(() => _myLocationEnabled = true);

          if (_isPicking) {
            await _dropPin(currentLocation);
          } else {
            await _selectFishingSpot(null, dismissIfNull: true);
          }

          // Move map after pin changes so widgets are hidden/shown correctly.
          await _moveMap(
            currentLocation,
            zoomToDefault: !_gpsTrailManager.hasActiveTrail,
          );
        }
      },
    );
  }

  Widget _buildZoomExtentsButton() {
    if (!widget.showZoomExtentsButton) {
      return const SizedBox();
    }

    return FloatingButton.icon(
      padding: const EdgeInsets.only(
        left: paddingDefault,
        right: paddingDefault,
        bottom: paddingDefault,
      ),
      tooltip: L10n.get.app.mapPageShowAllTooltip,
      icon: Icons.zoom_out_map,
      onPressed: () async {
        var bounds = FishingSpots.mapBounds(_fishingSpotManager.list());
        if (bounds == null) {
          return;
        }

        await _selectFishingSpot(null, dismissIfNull: true);

        // Move map after updating fishing spot so widgets are hidden/shown
        // correctly.
        await _mapController?.animateToBounds(bounds);
      },
    );
  }

  Widget _buildGpsTrailButton() {
    if (!widget.showGpsTrailButton || _isPicking) {
      return const SizedBox();
    }

    Future<void> Function() onPressed = () async {
      // iOS keeps tracking in the background with "When In Use" permission,
      // since tracking starts while the app is in the foreground. Requesting
      // "Always" on iOS lets Mapbox's telemetry run GPS in the background
      // indefinitely, draining the battery (#1210).
      var isGranted = await requestLocationPermissionIfNeeded(
        context,
        requestAlways: IoWrapper.get.isAndroid,
      );
      if (isGranted && mounted) {
        _gpsTrailManager.startTracking(context);
      }
    };

    var tooltip = L10n.get.app.mapPageStartTrackingTooltip;
    if (_gpsTrailManager.hasActiveTrail) {
      tooltip = L10n.get.app.mapPageStopTrackingTooltip;
      onPressed = () => _gpsTrailManager.stopTracking();
    }

    return Padding(
      padding: const EdgeInsets.only(
        left: paddingDefault,
        right: paddingDefault,
        bottom: paddingDefault,
      ),
      child: BadgeContainer(
        isBadgeVisible: _gpsTrailManager.hasActiveTrail,
        child: FloatingButton.icon(
          padding: insetsZero,
          tooltip: tooltip,
          icon: iconGpsTrail,
          onPressed: () {
            // Always allow users to stop tracking, regardless of subscription
            // status. This handles an edge case where their membership runs
            // out while a GPS trail is active.
            if (SubscriptionManager.get.isPro ||
                _gpsTrailManager.hasActiveTrail) {
              onPressed();
            } else {
              AnglersLogProPage.present(context);
            }
          },
        ),
      ),
    );
  }

  Widget _buildAddButton() {
    if (_isPicking && _pickerSettings!.isStatic) {
      return const SizedBox();
    }

    return FloatingButton.icon(
      padding: const EdgeInsets.only(
        left: paddingDefault,
        right: paddingDefault,
        bottom: paddingDefault,
      ),
      tooltip: L10n.get.app.mapPageAddTooltip,
      icon: Icons.add,
      onPressed: () async {
        _didAddFishingSpot = true;
        await _updateDroppedPin();
      },
    );
  }

  Widget _buildFishingSpot() {
    var fishingSpot = _activeFishingSpot;
    if (_isDismissingFishingSpot && _oldFishingSpot != null) {
      fishingSpot = _oldFishingSpot;
    }

    // If the map isn't yet setup, but there's a picked spot, use that for
    // rendering. This allows us to calculate the padding for Mapbox
    // attributions, and shows a smoother transition when selecting a symbol.
    fishingSpot ??= _pickerSettings?.controller.value;

    Widget details = const SizedBox();
    if (fishingSpot != null) {
      details = Padding(
        padding: insetsTopSmall,
        child: FishingSpotDetails(
          fishingSpot,
          containerKey: _fishingSpotKey,
          isNewFishingSpot: _isDroppedPin,
          isPicking: _isPicking,
          showDirections: !_isPicking || _pickerSettings!.isStatic,
          showActionButtons: widget.showFishingSpotActionButtons,
        ),
      );
    }

    var container = Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: const EdgeInsets.only(
          left: paddingDefault,
          right: paddingDefault,
          bottom: paddingDefault,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [_buildAttribution(), details],
        ),
      ),
    );

    return SafeArea(
      child: SlideUpTransition(
        isVisible: !_isDismissingFishingSpot && fishingSpot != null,
        onDismissed: () => _selectFishingSpot(null),
        child: container,
      ),
    );
  }

  Widget _buildNewFishingSpotTarget() {
    return ValueListenableBuilder<bool>(
      valueListenable: _isTargetShowingNotifier,
      builder: (_, isShowing, __) {
        return MapTarget(
          isShowing: _isTargetShowingNotifier.value,
          mapType: _mapType,
        );
      },
    );
  }

  Widget _buildNoSelectionMapAttribution() {
    return SafeArea(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Padding(padding: insetsDefault, child: _buildAttribution()),
      ),
    );
  }

  Widget _buildAttribution() {
    return MapboxAttribution(mapController: _mapController, mapType: _mapType);
  }

  void _updateAttributionMargin() {
    // Called from addPostFrameCallback, which can fire after this widget is
    // disposed - context is only safe to use once mounted is confirmed.
    if (!mounted) {
      return;
    }
    updateMapAttributionMargin(_fishingSpotKey, _mapController, context);
  }

  Future<void> _setupMap() async {
    _mapController?.removeOnSymbolTapped(_onSymbolTapped);
    _mapController?.addOnSymbolTapped(_onSymbolTapped);
    _mapController?.setAllowSymbolOverlap(true);

    await _updateSymbols(
      selectedFishingSpot:
          _activeFishingSpot ?? _pickerSettings?.controller.value,
    );
    _setupPickerIfNeeded();
    _setupOrUpdateGpsTrail();
  }

  Future<void> _onSymbolTapped(Symbol symbol) async {
    return _selectFishingSpot(symbol.fishingSpot, animateMapMovement: true);
  }

  Symbol? _findSymbol(FishingSpot fishingSpot) {
    return _mapController?.symbols.firstWhereOrNull(
      (s) => fishingSpot.id == s.fishingSpot?.id,
    );
  }

  Future<void> _updateSymbols({required FishingSpot? selectedFishingSpot}) {
    var future = _syncSymbols(selectedFishingSpot: selectedFishingSpot);
    _symbolSyncFuture = future;
    return future.whenComplete(() {
      // Only clear if this is still the most recent sync; an overlapping
      // call may have started (and not yet finished) since this one began.
      if (identical(_symbolSyncFuture, future)) {
        _symbolSyncFuture = null;
      }
    });
  }

  Future<void> _syncSymbols({required FishingSpot? selectedFishingSpot}) async {
    var fishingSpotSymbols = _mapController?.fishingSpotSymbols ?? <Symbol>{};

    // Update and remove symbols, syncing them with FishingSpotManager.
    var symbolsToRemove = <Symbol>[];
    for (var symbol in fishingSpotSymbols) {
      var spot = _fishingSpotManager.entity(symbol.fishingSpot!.id);
      if (spot == null) {
        symbolsToRemove.add(symbol);
      } else if (symbol.fishingSpot != spot) {
        symbol
          ..options.latLng = spot.latLng
          ..metadata.fishingSpot = spot;
        await _mapController?.updateSymbol(symbol);
      }
    }
    await _mapController?.removeSymbols(symbolsToRemove);

    // Add symbols for new fishing spots.
    var spotsWithoutSymbols = _fishingSpotManager.list().whereNot(
      (spot) => fishingSpotSymbols.containsWhere(
        (symbol) => symbol.fishingSpot!.id == spot.id,
      ),
    );

    await _mapController?.addSymbols(
      spotsWithoutSymbols
          .map(
            (s) => Symbols.fromFishingSpot(
              s,
              isActive: selectedFishingSpot?.id == s.id,
            ),
          )
          .toList(),
    );

    // Need to reset fishingSpotSymbols variable after adding new symbols.
    fishingSpotSymbols = _mapController?.fishingSpotSymbols ?? <Symbol>{};

    // Now that symbols are updated, select the passed in fishing spot.
    FishingSpot? activeFishingSpot = fishingSpotSymbols
        .firstWhereOrNull((s) => s.fishingSpot!.id == selectedFishingSpot?.id)
        ?.fishingSpot;

    // Reset the active symbol to one of the updated symbols.
    _activeSymbol = fishingSpotSymbols.firstWhereOrNull(
      (s) => s.fishingSpot!.id == activeFishingSpot?.id,
    );
    if (_hasActiveSymbol) {
      _selectFishingSpot(_activeSymbol!.fishingSpot);
    } else {
      // Ensure we deselect the active fishing spot if it was deleted.
      _selectFishingSpot(null);
    }
  }

  Future<void> _updateDroppedPin() {
    var inFlightUpdate = _droppedPinUpdateFuture;
    if (inFlightUpdate != null) {
      // Have the in-flight update re-run once it finishes, and let callers
      // wait for that re-run to complete.
      _needsDroppedPinUpdate = true;
      return inFlightUpdate;
    }
    return _droppedPinUpdateFuture = _runDroppedPinUpdates();
  }

  Future<void> _runDroppedPinUpdates() async {
    try {
      do {
        _needsDroppedPinUpdate = false;
        await _moveDroppedPinToCamera();
      } while (_needsDroppedPinUpdate && mounted);
    } finally {
      // Cleared synchronously when the loop exits, so a call arriving after
      // the last loop check starts a new update instead of being dropped.
      _droppedPinUpdateFuture = null;
    }
  }

  Future<void> _moveDroppedPinToCamera() async {
    final latLng = (await _mapController?.cameraPosition())?.latLng;
    if (latLng == null) {
      _log.w("Can't update dropped pin with null position");
      return;
    }

    // Camera didn't actually move, no need to do anything.
    if (latLng.isSameLocation(_activeFishingSpot?.latLng)) {
      return;
    }

    _log.d("Updating dropped pin");
    _isTargetShowingNotifier.value = false;
    await _dropPin(latLng);
  }

  void _updateTarget() {
    if (!_hasActiveDroppedPin) {
      return;
    }

    var isMoving = _mapController?.isCameraMoving;
    if (isMoving == null) {
      return;
    }

    // Only show the target here; hiding it and updating the dropped pin waits
    // for the map to be idle (see _onMapIdle). A gesture ending doesn't mean
    // the camera has stopped. On Android, Mapbox continues with a fling or
    // zoom animation, and the move gesture can end and restart mid-pinch.
    // Updating the pin then reads a mid-animation position and starts a
    // camera animation that fights the user's gesture, freezing the map
    // (https://github.com/cohenadair/anglers-log/issues/1186).
    if (isMoving) {
      _isTargetShowingNotifier.value = true;
    }
  }

  void _onMapIdle() {
    if (!_hasActiveDroppedPin || (_mapController?.isCameraMoving ?? true)) {
      return;
    }
    _isTargetShowingNotifier.value = false;
    _updateDroppedPin();
  }

  void _updateGpsTrail(EntityEvent<GpsTrail> event) {
    if (_isPicking) {
      return;
    }

    _setupOrUpdateGpsTrail();

    // Update FAB.
    if (event.type == GpsTrailEventType.startTracking ||
        event.type == GpsTrailEventType.endTracking) {
      setState(() {});
    }

    if (event.type == GpsTrailEventType.endTracking && event.entity != null) {
      present(context, GpsTrailPage(event.entity!, isPresented: true));
    }
  }

  void _onUserPreferenceUpdate(String event) {
    if (event == UserPreferenceManager.keyMapType) {
      setState(() => _mapType = MapType.of(context));
    }
  }

  Future<void> _setupOrUpdateGpsTrail() async {
    if (_isPicking) {
      return;
    }

    var gpsTrail = _gpsTrailManager.activeTrial;
    if (gpsTrail == null) {
      await _activeTrail?.clear();
      _activeTrail = null;
      return;
    }

    _activeTrail ??= SymbolTrail(_mapController);

    if (mounted) {
      await _activeTrail!.draw(context, _gpsTrailManager.activeTrial!);
    }

    if (gpsTrail.points.isEmpty) {
      return;
    }

    await _mapController?.animateCamera(
      CameraPosition(
        latLng: gpsTrail.points.last.latLng,
        zoom: (await _mapController?.cameraPosition())?.zoom,
      ),
      easeIn: true,
    );
  }

  /// Drops a pin at an existing fishing spot near [latLng], at [spot] if a
  /// nearby spot doesn't exist, or at [latLng] as a brand new, unsaved, spot.
  Future<void> _dropPin(LatLng latLng, [FishingSpot? spot]) {
    var future = _dropPinQueue.then((_) => _dropPinNow(latLng, spot));
    _dropPinQueue = future.catchError(
      (Object e, StackTrace stackTrace) =>
          _log.e(e, reason: "Failed to drop pin", stackTrace: stackTrace),
    );
    return future;
  }

  Future<void> _dropPinNow(LatLng latLng, FishingSpot? spot) async {
    // Select an existing fishing spot if found within the user's radius.
    var fishingSpot = _fishingSpotManager.withinPreferenceRadius(latLng);

    if (fishingSpot == null) {
      // Add a new pin to the map. _didAddFishingSpot is consumed before any
      // await, so an add button tap made while this drop is in progress
      // isn't cleared by it, and applies to the next drop instead.
      fishingSpot = spot ?? FishingSpot()
        ..id = _didAddFishingSpot
            ? randomId()
            : _activeFishingSpot?.id ?? randomId()
        ..lat = latLng.lat
        ..lng = latLng.lng;
      _didAddFishingSpot = false;
      await _mapController?.addSymbol(
        Symbols.fromFishingSpot(fishingSpot, isActive: true),
      );
    }

    // Select the new pin. This is awaited so the previous dropped pin is
    // removed (and _activeSymbol updated) before another pin can be dropped.
    await _selectFishingSpot(fishingSpot, animateMapMovement: true);
    _pickerSettings?.controller.value = fishingSpot;
  }

  Future<void> _selectFishingSpot(
    FishingSpot? fishingSpot, {
    bool animateMapMovement = false,
    // When true and fishingSpot == null, the current fishing spot widget is
    // animated out of view.
    bool dismissIfNull = false,
  }) async {
    var newActiveSymbol = _activeSymbol;
    var newIsDismissingFishingSpot = _isDismissingFishingSpot;
    var newOldFishingSpot = _oldFishingSpot;

    if (_isDroppedPin) {
      // Remove the current dropped pin, if one exists.
      if (_hasActiveSymbol) {
        await _mapController?.removeSymbol(_activeSymbol!);
      }
      newActiveSymbol = null;
    } else if (_hasActiveFishingSpot) {
      // Mark the active symbol as inactive.
      _activeSymbol!.options.pin = _activeFishingSpot!.id == fishingSpot?.id
          ? .active
          : .inactive;
      await _mapController?.updateSymbol(_activeSymbol!);
    }

    if (fishingSpot == null) {
      newActiveSymbol = null;

      if (dismissIfNull) {
        newOldFishingSpot = _activeSymbol?.fishingSpot;
        newIsDismissingFishingSpot = newOldFishingSpot != null;
      } else {
        newIsDismissingFishingSpot = false;
      }

      // Ensure annotation image is updated by redrawing the map. A redraw is
      // only required on Android.
      if (IoWrapper.get.isAndroid) {
        _mapController?.redraw();
      }
    } else {
      // Find the symbol associated with the given fishing spot.
      newActiveSymbol = _findSymbol(fishingSpot);

      if (newActiveSymbol == null) {
        // The map may not have finished its initial symbol sync yet (for
        // example, a fishing spot picked from search immediately after the
        // map page opens, before _setupMap's _updateSymbols call
        // completes). Wait for that sync rather than adding the symbol
        // ourselves here, since it's already about to add one for every
        // spot, including this one — adding it here too would race it and
        // leave two symbols for the same fishing spot.
        var syncFuture = _symbolSyncFuture;
        if (syncFuture != null) {
          await syncFuture;
          newActiveSymbol = _findSymbol(fishingSpot);
        }
      }

      if (newActiveSymbol == null) {
        // Still missing after waiting for any in-flight sync (or there was
        // none running) — add it directly instead of leaving the selection
        // stuck with no visible pin.
        await _mapController?.addSymbol(
          Symbols.fromFishingSpot(fishingSpot, isActive: true),
        );
        newActiveSymbol = _findSymbol(fishingSpot);
      }

      if (newActiveSymbol == null) {
        _log.e("Couldn't find symbol associated with fishing spot");
      } else {
        // Update map.
        newActiveSymbol.options.pin = .active;
        await _mapController?.updateSymbol(newActiveSymbol);

        _moveMap(
          newActiveSymbol.latLng,
          animate: animateMapMovement,
          zoomToDefault: false,
        );
      }
    }

    // The map may be refreshed while being disposed (for example, as part of
    // a listener being notified). Ensure it is still safe to update.
    if (!mounted) {
      return;
    }
    setState(() {
      _activeSymbol = newActiveSymbol;
      _isDismissingFishingSpot = newIsDismissingFishingSpot;
      _oldFishingSpot = newOldFishingSpot;
    });
    // Must be done in an addPostFrameCallback because the attribution's
    // padding depends on a post-rendered widget.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _updateAttributionMargin(),
    );
  }

  void _setupPickerIfNeeded() {
    if (!_isPicking || _hasActiveSymbol) {
      return;
    }

    // If the picked spot isn't already selected, it means it doesn't exist,
    // so drop a pin. Note that _dropPin checks for existing fishing spots that
    // are close by.
    var selectedValue = _pickerSettings?.controller.value;
    if (selectedValue != null) {
      _dropPin(selectedValue.latLng, selectedValue);
      return;
    }

    // If there is no picker value, fallback on the user's current location.
    _dropPin(_locationMonitor.currentLatLng ?? LatLngs.zero);
  }

  Future<void> _moveMap(
    LatLng latLng, {
    bool animate = true,
    bool zoomToDefault = false,
  }) async {
    // The map is already at the desired position, no need to do anything.
    final pos = await _mapController?.cameraPosition();
    if (latLng.isSameLocation(pos?.latLng)) {
      return;
    }

    var zoom = pos?.zoom;
    if (zoom == null || zoomToDefault) {
      zoom = mapZoomDefault;
    }

    var update = CameraPosition(latLng: latLng, zoom: zoom);

    if (animate) {
      await _mapController?.animateCamera(update);
    } else {
      await _mapController?.moveCamera(update);
    }
  }
}

class FishingSpotMapPickerSettings {
  late final InputController<FishingSpot> controller;

  /// When non-null, a "NEXT" button is rendered in the search bar.
  final VoidCallback? onNext;

  final bool isStatic;

  FishingSpotMapPickerSettings({
    required this.controller,
    this.onNext,
    this.isStatic = false,
  });

  FishingSpotMapPickerSettings._static(FishingSpot fishingSpot)
    : this(
        controller: InputController<FishingSpot>()..value = fishingSpot,
        isStatic: true,
      );
}
