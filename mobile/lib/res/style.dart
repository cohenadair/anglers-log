import 'package:adair_flutter_lib/res/theme.dart';
import 'package:material_ui/material_ui.dart';

List<BoxShadow> boxShadowDefault(BuildContext context) {
  return [
    BoxShadow(
      color: context.colorBoxShadow,
      blurRadius: 1.0,
      offset: const Offset(0, 1.0),
    ),
  ];
}
