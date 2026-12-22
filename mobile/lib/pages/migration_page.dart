import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/pages/scroll_page.dart';
import 'package:adair_flutter_lib/res/anim.dart';
import 'package:adair_flutter_lib/res/dimen.dart';
import 'package:adair_flutter_lib/widgets/loading.dart';
import 'package:adair_flutter_lib/widgets/transparent_app_bar.dart';
import 'package:adair_flutter_lib/widgets/watermark_logo.dart';
import 'package:adair_flutter_lib/widgets/work_result.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';

import '../channels/migration_channel.dart';
import '../database/legacy_importer.dart';
import '../widgets/data_importer.dart';
import '../wrappers/services_wrapper.dart';

class MigrationPage extends StatefulWidget {
  @override
  State<MigrationPage> createState() => _MigrationPageState();
}

class _MigrationPageState extends State<MigrationPage> {
  late Future<LegacyJsonResult?> _legacyJsonResult;

  ServicesWrapper get _servicesWrapper => ServicesWrapper.of(context);

  @override
  void initState() {
    super.initState();
    _legacyJsonResult = legacyJson(_servicesWrapper);
  }

  @override
  Widget build(BuildContext context) {
    return ScrollPage(
      appBar: TransparentAppBar(context),
      extendsBodyBehindAppBar: true,
      padding: insetsHorizontalDefaultBottomDefault,
      children: [
        FutureBuilder<LegacyJsonResult?>(
          future: _legacyJsonResult,
          builder: (context, snapshot) {
            Widget child;
            if (snapshot.connectionState != ConnectionState.done) {
              child = const Loading();
            } else if (snapshot.hasData) {
              child = _buildImporter(snapshot.data!);
            } else {
              child = _buildMigrationAlreadyDone();
            }

            return AnimatedSwitcher(
              duration: animDurationDefault,
              child: child,
            );
          },
        ),
      ],
    );
  }

  Widget _buildMigrationAlreadyDone() {
    return Column(
      children: [
        Center(
          child: WatermarkLogo(
            icon: Icons.sync,
            title: L10n.get.app.migrationPageTitle,
          ),
        ),
        Container(height: paddingDefault),
        Text(
          L10n.get.app.migrationPageNothingToDoDescription,
          style: Theme.of(context).textTheme.titleMedium,
          textAlign: TextAlign.center,
        ),
        Container(height: paddingDefault),
        WorkResult.success(
          description: L10n.get.app.migrationPageNothingToDoSuccess,
        ),
      ],
    );
  }

  Widget _buildImporter(LegacyJsonResult legacyResult) {
    return DataImporter(
      importer: LegacyImporter.migrate(legacyResult),
      watermarkIcon: Icons.sync,
      titleText: L10n.get.app.migrationPageTitle,
      descriptionText: L10n.get.app.migrationPageDescription,
      errorText: L10n.get.app.migrationPageError,
      loadingText: L10n.get.app.migrationPageLoading,
      successText: L10n.get.app.migrationPageSuccess,
      feedbackPageTitle: L10n.get.app.migrationPageFeedbackTitle,
    );
  }
}
