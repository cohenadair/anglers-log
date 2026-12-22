import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/utils/validator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';

import '../angler_manager.dart';
import '../model/gen/anglers_log.pb.dart';
import '../pages/save_name_page.dart';
import '../utils/protobuf_utils.dart';

class SaveAnglerPage extends StatelessWidget {
  final Angler? oldAngler;

  const SaveAnglerPage() : oldAngler = null;

  const SaveAnglerPage.edit(this.oldAngler);

  @override
  Widget build(BuildContext context) {
    var anglerManager = AnglerManager.of(context);

    return SaveNamePage(
      title: oldAngler == null
          ? Text(L10n.get.app.saveAnglerPageNewTitle)
          : Text(L10n.get.app.saveAnglerPageEditTitle),
      oldName: oldAngler?.name,
      onSave: (newName) {
        anglerManager.addOrUpdate(
          Angler()
            ..id = oldAngler?.id ?? randomId()
            ..name = newName!,
        );
        return true;
      },
      validator: NameValidator(
        nameExistsMessage: (_) => L10n.get.app.saveAnglerPageExistsMessage,
        nameExists: (name) => anglerManager.nameExists(name),
      ),
    );
  }
}
