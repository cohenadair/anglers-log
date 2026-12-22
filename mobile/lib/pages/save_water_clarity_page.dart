import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/utils/validator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';

import '../model/gen/anglers_log.pb.dart';
import '../pages/save_name_page.dart';
import '../utils/protobuf_utils.dart';
import '../water_clarity_manager.dart';

class SaveWaterClarityPage extends StatelessWidget {
  final WaterClarity? oldWaterClarity;

  const SaveWaterClarityPage() : oldWaterClarity = null;

  const SaveWaterClarityPage.edit(this.oldWaterClarity);

  @override
  Widget build(BuildContext context) {
    var waterClarityManager = WaterClarityManager.of(context);

    return SaveNamePage(
      title: oldWaterClarity == null
          ? Text(L10n.get.app.saveWaterClarityPageNewTitle)
          : Text(L10n.get.app.saveWaterClarityPageEditTitle),
      oldName: oldWaterClarity?.name,
      onSave: (newName) {
        waterClarityManager.addOrUpdate(
          WaterClarity()
            ..id = oldWaterClarity?.id ?? randomId()
            ..name = newName!,
        );
        return true;
      },
      validator: NameValidator(
        nameExistsMessage: (_) =>
            L10n.get.app.saveWaterClarityPageExistsMessage,
        nameExists: (name) => waterClarityManager.nameExists(name),
      ),
    );
  }
}
