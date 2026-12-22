import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/utils/dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';

void showDiscardChangesDialog(BuildContext context, [VoidCallback? onDiscard]) {
  showDestructiveDialog(
    context: context,
    description: Text(L10n.get.app.formPageConfirmBackDesc),
    destroyText: L10n.get.app.formPageConfirmBackAction,
    onTapDestroy: () {
      if (onDiscard == null) {
        Navigator.of(context).pop();
      } else {
        onDiscard();
      }
    },
  );
}
