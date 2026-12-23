import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/pages/pro_page.dart';
import 'package:adair_flutter_lib/res/theme.dart';
import 'package:adair_flutter_lib/utils/page.dart' as page;
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';

class AnglersLogProPage extends StatelessWidget {
  static void present(BuildContext context) {
    page.present(context, const AnglersLogProPage());
  }

  final bool embedsInScrollPage;

  const AnglersLogProPage({this.embedsInScrollPage = true});

  @override
  Widget build(BuildContext context) {
    return ProPage(
      features: [
        ProPageFeatureRow("*${L10n.get.app.proPageBackup}"),
        ProPageFeatureRow(L10n.get.app.proPageCsv),
        ProPageFeatureRow(L10n.get.app.proPageAtmosphere),
        ProPageFeatureRow(L10n.get.app.proPageReports),
        ProPageFeatureRow(L10n.get.app.proPageCustomFields),
        ProPageFeatureRow(L10n.get.app.proPageGpsTrails),
        ProPageFeatureRow(L10n.get.app.proPageCopyCatch),
        ProPageFeatureRow(L10n.get.app.proPageSpeciesCounter),
        ProPageFeatureRow(L10n.get.app.proPageCatchListSubtitle),
        ProPageFeatureRow(L10n.get.app.proPageFishingLicenses),
      ],
      embedsInScrollPage: embedsInScrollPage,
      footnote: _buildBackupWarning(context),
    );
  }

  Widget _buildBackupWarning(BuildContext context) {
    return Text(
      "*${L10n.get.app.proPageBackupWarning}",
      style: context.styleSubtext,
    );
  }
}
