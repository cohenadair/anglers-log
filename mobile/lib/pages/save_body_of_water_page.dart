import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/utils/validator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';

import '../body_of_water_manager.dart';
import '../model/gen/anglers_log.pb.dart';
import '../pages/save_name_page.dart';
import '../utils/protobuf_utils.dart';

class SaveBodyOfWaterPage extends StatelessWidget {
  final BodyOfWater? oldBodyOfWater;

  const SaveBodyOfWaterPage() : oldBodyOfWater = null;

  const SaveBodyOfWaterPage.edit(this.oldBodyOfWater);

  @override
  Widget build(BuildContext context) {
    var bodyOfWaterManager = BodyOfWaterManager.of(context);

    return SaveNamePage(
      title: oldBodyOfWater == null
          ? Text(L10n.get.app.saveBodyOfWaterPageNewTitle)
          : Text(L10n.get.app.saveBodyOfWaterPageEditTitle),
      oldName: oldBodyOfWater?.name,
      onSave: (newName) {
        bodyOfWaterManager.addOrUpdate(
          BodyOfWater()
            ..id = oldBodyOfWater?.id ?? randomId()
            ..name = newName!,
        );
        return true;
      },
      validator: NameValidator(
        nameExistsMessage: (_) => L10n.get.app.saveBodyOfWaterPageExistsMessage,
        nameExists: (name) => bodyOfWaterManager.nameExists(name),
      ),
    );
  }
}
