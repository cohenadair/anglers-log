import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';

String formatCoordinate(double value, [int numberOfDecimalPlaces = 6]) {
  return value.toStringAsFixed(numberOfDecimalPlaces);
}

String formatLatLng({
  required BuildContext context,
  required double lat,
  required double lng,
  bool includeLabels = true,
}) {
  return includeLabels
      ? L10n.get.app.latLng(formatCoordinate(lat), formatCoordinate(lng))
      : L10n.get.app.latLngNoLabels(
          formatCoordinate(lat),
          formatCoordinate(lng),
        );
}
