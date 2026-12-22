import 'package:material_ui/material_ui.dart';
import 'package:mobile/fishing_spot_manager.dart';

import '../catch_manager.dart';
import '../model/gen/anglers_log.pb.dart';
import '../utils/protobuf_utils.dart';
import 'map_controller.dart';

class SymbolTrail {
  final MapController? _mapController;
  final void Function(Id catchId)? _onCatchSymbolTapped;
  final List<Symbol> _symbols = [];

  SymbolTrail(this._mapController, [this._onCatchSymbolTapped]) {
    _mapController?.addOnSymbolTapped(_onSymbolTapped);
  }

  Future<void> clear() async {
    _mapController?.removeSymbols(_symbols);
    _mapController?.removeOnSymbolTapped(_onSymbolTapped);
  }

  Future<void> draw(
    BuildContext context,
    GpsTrail trail, {
    bool includeCatches = false,
  }) async {
    // Nothing needs to be added, exit early.
    if (_symbols.length == trail.points.length) {
      return;
    }

    var symbols = <Symbol>[];
    for (int i = 0; i < trail.points.length; i++) {
      // Symbol already exists for this point.
      if (_symbols.length <= i) {
        symbols.add(Symbols.fromGpsTrailPoint(trail.points[i]));
      }
    }

    if (includeCatches) {
      var catches = CatchManager.get.catchesForGpsTrail(trail);
      for (var cat in catches) {
        final spot = FishingSpotManager.get.entity(cat.fishingSpotId)!;
        symbols.add(Symbols.fromFishingSpot(spot)..metadata.catchId = cat.id);
      }
    }

    await _mapController?.addSymbols(symbols);
    _symbols.addAll(symbols);
  }

  void _onSymbolTapped(Symbol symbol) {
    if (_onCatchSymbolTapped == null || !symbol.metadata.hasCatchId()) {
      return;
    }
    _onCatchSymbolTapped(symbol.metadata.catchId);
  }
}
