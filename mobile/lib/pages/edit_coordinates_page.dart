import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/res/dimen.dart';
import 'package:adair_flutter_lib/res/theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/location_monitor.dart';
import 'package:mobile/pages/details_map_page.dart';
import 'package:mobile/res/theme.dart';
import 'package:mobile/utils/protobuf_utils.dart';
import 'package:mobile/utils/string_utils.dart';

import '../map/map_controller.dart';
import '../model/gen/anglers_log.pb.dart';
import '../widgets/default_mapbox_map.dart';
import '../widgets/input_controller.dart';
import '../widgets/map_target.dart';

class EditCoordinatesPage extends StatefulWidget {
  final InputController<FishingSpot> controller;

  const EditCoordinatesPage(this.controller);

  @override
  State<EditCoordinatesPage> createState() => _EditCoordinatesPageState();
}

class _EditCoordinatesPageState extends State<EditCoordinatesPage> {
  MapController? _mapController;
  bool _isTargetShowing = false;
  Symbol? _fishingSpotSymbol;

  LocationMonitor get _locationMonitor => LocationMonitor.get;

  FishingSpot get _fishingSpot => widget.controller.value!;

  @override
  Widget build(BuildContext context) {
    return DetailsMapPage(
      controller: _mapController,
      map: _buildMap(),
      details: _buildCoordinates(),
      children: [_buildTarget()],
    );
  }

  @override
  void initState() {
    super.initState();

    if (!widget.controller.hasValue) {
      var currentLatLng = _locationMonitor.currentLatLng ?? LatLngs.zero;
      widget.controller.value = FishingSpot(
        lat: currentLatLng.lat,
        lng: currentLatLng.lng,
      );
    }
  }

  DefaultMapboxMap _buildMap() {
    return DefaultMapboxMap(
      startPosition: _fishingSpot.latLng,
      onMapIdle: (_) => _onMapIdle(),
      onMapCreated: (controller) async {
        setState(() => _mapController = controller);
        _mapController?.onMapMoveCallback = _updateTarget;

        final symbol = Symbols.fromFishingSpot(_fishingSpot, isActive: true);
        await _mapController?.addSymbol(symbol);
        // ID is empty if the map was disposed (e.g. the user navigated away)
        // before the symbol finished being added.
        _fishingSpotSymbol = symbol.id.isEmpty ? null : symbol;
      },
    );
  }

  Widget _buildTarget() {
    return MapTarget(isShowing: _isTargetShowing);
  }

  Widget _buildCoordinates() {
    return Column(
      children: [
        Text(
          formatLatLng(
            context: context,
            lat: _fishingSpot.lat,
            lng: _fishingSpot.lng,
          ),
          style: context.stylePrimary,
        ),
        Container(height: paddingDefault),
        Text(
          L10n.get.app.editCoordinatesHint,
          style: context.styleSubtitle,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  void _updateTarget() {
    if (_mapController?.isCameraMoving ?? false) {
      setState(() => _isTargetShowing = true);
    } else {
      // The map can still be gliding, so the final position is set when the
      // map is idle (see _onMapIdle). Saving here as well means the move isn't
      // lost if the user leaves the page before then.
      _updateFishingSpot();
    }
  }

  Future<void> _onMapIdle() async {
    // The target only shows after a gesture. Without one (e.g. when the map
    // first loads), the user hasn't changed the coordinates.
    if (!_isTargetShowing || (_mapController?.isCameraMoving ?? true)) {
      return;
    }

    setState(() => _isTargetShowing = false);
    await _updateFishingSpot();

    if (_fishingSpotSymbol == null) {
      return;
    }

    _fishingSpotSymbol!.options.latLng = _fishingSpot.latLng;
    await _mapController?.updateSymbol(_fishingSpotSymbol!);
  }

  Future<void> _updateFishingSpot() async {
    final camera = await _mapController?.cameraPosition();
    if (camera == null || !mounted) {
      return;
    }

    setState(() {
      widget.controller.value = _fishingSpot.deepCopy()
        ..lat = camera.latLng.lat
        ..lng = camera.latLng.lng;
    });
  }
}
