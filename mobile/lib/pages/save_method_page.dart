import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/utils/validator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';

import '../method_manager.dart';
import '../model/gen/anglers_log.pb.dart';
import '../pages/save_name_page.dart';
import '../utils/protobuf_utils.dart';

class SaveMethodPage extends StatelessWidget {
  final Method? oldMethod;

  const SaveMethodPage() : oldMethod = null;

  const SaveMethodPage.edit(this.oldMethod);

  @override
  Widget build(BuildContext context) {
    var methodManager = MethodManager.of(context);

    return SaveNamePage(
      title: oldMethod == null
          ? Text(L10n.get.app.saveMethodPageNewTitle)
          : Text(L10n.get.app.saveMethodPageEditTitle),
      oldName: oldMethod?.name,
      onSave: (newName) {
        methodManager.addOrUpdate(
          Method()
            ..id = oldMethod?.id ?? randomId()
            ..name = newName!,
        );
        return true;
      },
      validator: NameValidator(
        nameExistsMessage: (_) => L10n.get.app.saveMethodPageExistsMessage,
        nameExists: (name) => methodManager.nameExists(name),
      ),
    );
  }
}
