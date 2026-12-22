import 'package:adair_flutter_lib/res/dimen.dart';
import 'package:adair_flutter_lib/utils/widget.dart';
import 'package:adair_flutter_lib/wrappers/io_wrapper.dart';
import 'package:material_ui/material_ui.dart';

import 'map_controller.dart';

const mapZoomDefault = 13.0;

// From https://sciencing.com/convert-distances-degrees-meters-7858322.html.
const metersPerDegree = 111139;

/// Updates the Mapbox native logo and attribution margin so they appear above
/// the widget identified by [detailsKey]. Uses the same formula as
/// [FishingSpotMap].
void updateMapAttributionMargin(
  GlobalKey detailsKey,
  MapController? controller,
  BuildContext context,
) {
  final height = detailsKey.globalPosition()?.height ?? 0;
  // The iOS Mapbox SDK automatically offsets ornaments by the safe area, but
  // the Android SDK uses raw screen-bottom offsets, so we add it manually.
  final androidBottomInset = IoWrapper.get.isAndroid
      ? MediaQuery.of(context).viewPadding.bottom
      : 0.0;
  controller?.updateLogoAndAttributionMarginBottom(
    (height > 0 ? height + 2 * paddingDefault : 0) + androidBottomInset,
  );
}
