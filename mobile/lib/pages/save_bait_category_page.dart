import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/utils/validator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';

import '../bait_category_manager.dart';
import '../model/gen/anglers_log.pb.dart';
import '../pages/save_name_page.dart';
import '../utils/protobuf_utils.dart';

class SaveBaitCategoryPage extends StatelessWidget {
  final BaitCategory? oldBaitCategory;

  const SaveBaitCategoryPage() : oldBaitCategory = null;

  const SaveBaitCategoryPage.edit(this.oldBaitCategory);

  @override
  Widget build(BuildContext context) {
    var baitCategoryManager = BaitCategoryManager.of(context);

    return SaveNamePage(
      title: oldBaitCategory == null
          ? Text(L10n.get.app.saveBaitCategoryPageNewTitle)
          : Text(L10n.get.app.saveBaitCategoryPageEditTitle),
      oldName: oldBaitCategory?.name,
      onSave: (newName) {
        baitCategoryManager.addOrUpdate(
          BaitCategory()
            ..id = oldBaitCategory?.id ?? randomId()
            ..name = newName!,
        );
        return true;
      },
      validator: NameValidator(
        nameExistsMessage: (_) =>
            L10n.get.app.saveBaitCategoryPageExistsMessage,
        nameExists: (name) => baitCategoryManager.nameExists(name),
      ),
    );
  }
}
