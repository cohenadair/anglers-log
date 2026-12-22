import 'package:adair_flutter_lib/widgets/animated_visibility.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/map/map_type.dart';

import '../res/gen/custom_icons.dart';

/// A "cross hairs" icon meant to pinpoint a point on the map.
class MapTarget extends StatelessWidget {
  final bool isShowing;
  final MapType? mapType;

  const MapTarget({this.isShowing = true, this.mapType});

  @override
  Widget build(BuildContext context) {
    return AnimatedVisibility(
      isVisible: isShowing,
      child: Center(
        child: Icon(
          CustomIcons.mapTarget,
          color: (mapType ?? MapType.of(context)).iconColor,
        ),
      ),
    );
  }
}
