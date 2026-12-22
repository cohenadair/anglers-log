import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/pages/scroll_page.dart';
import 'package:adair_flutter_lib/res/dimen.dart';
import 'package:adair_flutter_lib/widgets/transparent_app_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';

import '../widgets/data_importer.dart';

class ImportPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ScrollPage(
      appBar: TransparentAppBar(context),
      extendsBodyBehindAppBar: true,
      padding: insetsHorizontalDefaultBottomDefault,
      children: [
        DataImporter(
          watermarkIcon: Icons.cloud_download,
          titleText: L10n.get.app.importPageTitle,
          descriptionText: L10n.get.app.importPageDescription,
          errorText: L10n.get.app.importPageError,
          loadingText: L10n.get.app.importPageImportingData,
          successText: L10n.get.app.importPageSuccess,
          feedbackPageTitle: L10n.get.app.importPageErrorTitle,
        ),
      ],
    );
  }
}
