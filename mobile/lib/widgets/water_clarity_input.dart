import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/water_clarity_manager.dart';
import 'package:mobile/widgets/input_controller.dart';

import '../model/gen/anglers_log.pb.dart';
import '../pages/water_clarity_list_page.dart';
import 'entity_picker_input.dart';

class WaterClarityInput extends StatelessWidget {
  final IdInputController controller;

  const WaterClarityInput(this.controller);

  @override
  Widget build(BuildContext context) {
    return EntityPickerInput<WaterClarity>.single(
      manager: WaterClarityManager.of(context),
      controller: controller,
      title: L10n.get.app.fieldWaterClarityLabel,
      listPage: (settings) => WaterClarityListPage(pickerSettings: settings),
    );
  }
}
