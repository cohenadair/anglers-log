import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/res/theme.dart';
import 'package:adair_flutter_lib/widgets/checkbox_input.dart';
import 'package:adair_flutter_lib/widgets/loading.dart';
import 'package:adair_flutter_lib/wrappers/io_wrapper.dart';
import 'package:adair_flutter_lib/wrappers/url_launcher_wrapper.dart';
import 'package:flutter_svg/svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/map/map_type.dart';

import '../map/map_controller.dart';
import 'bottom_sheet_picker.dart';
import 'button.dart';
import 'our_bottom_sheet.dart';

class MapboxAttribution extends StatelessWidget {
  static const _urlMapbox = "https://www.mapbox.com/about/maps/";
  static const _urlOpenStreetMap = "http://www.openstreetmap.org/copyright";
  static const _urlImproveThisMap = "https://www.mapbox.com/map-feedback/";
  static const _urlMaxar = "https://www.maxar.com/";

  static const _size = Size(85, 20);

  final MapType? mapType;
  final MapController? mapController;

  const MapboxAttribution({this.mapType, this.mapController});

  @override
  Widget build(BuildContext context) {
    return Visibility(
      visible: false,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          SizedBox(
            width: _size.width,
            height: _size.height,
            child: SvgPicture.asset(
              "assets/mapbox-logo.svg",
              colorFilter: ColorFilter.mode(
                (mapType ?? MapType.of(context)).iconColor,
                BlendMode.srcIn,
              ),
            ),
          ),
          MinimumIconButton(
            icon: Icons.info_outline,
            onTap: () => showOurBottomSheet(context, _buildPicker),
          ),
        ],
      ),
    );
  }

  BottomSheetPicker _buildPicker(BuildContext context) {
    return BottomSheetPicker<String>(
      title: IoWrapper.get.isAndroid
          ? L10n.get.app.mapAttributionTitleAndroid
          : L10n.get.app.mapAttributionTitleApple,
      itemStyle: context.styleHyperlink,
      items: {
        L10n.get.app.mapAttributionMapbox: _urlMapbox,
        L10n.get.app.mapAttributionOpenStreetMap: _urlOpenStreetMap,
        L10n.get.app.mapAttributionImproveThisMap: _urlImproveThisMap,
        L10n.get.app.mapAttributionMaxar: _urlMaxar,
      },
      onPicked: (url) => UrlLauncherWrapper.get.launch(url!),
      footer: _buildFooter(),
    );
  }

  Widget _buildFooter() {
    if (mapController == null) {
      return const SizedBox();
    }

    return FutureBuilder<bool>(
      future: mapController!.isTelemetryEnabled(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Loading();
        }

        return CheckboxInput(
          label: L10n.get.app.mapAttributionTelemetryTitle,
          description: L10n.get.app.mapAttributionTelemetryDescription,
          value: snapshot.data!,
          onChanged: (isEnabled) async =>
              await mapController?.setTelemetryEnabled(isEnabled),
        );
      },
    );
  }
}
