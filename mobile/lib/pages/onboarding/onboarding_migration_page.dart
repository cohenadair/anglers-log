import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/res/dimen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/utils/widget_utils.dart';

import '../../database/legacy_importer.dart';
import '../../widgets/data_importer.dart';
import 'onboarding_page.dart';

class OnboardingMigrationPage extends StatefulWidget {
  final LegacyImporter importer;
  final ContextCallback? onNext;

  const OnboardingMigrationPage({required this.importer, this.onNext});

  @override
  OnboardingMigrationPageState createState() => OnboardingMigrationPageState();
}

class OnboardingMigrationPageState extends State<OnboardingMigrationPage> {
  var _nextEnabled = false;

  @override
  Widget build(BuildContext context) {
    return OnboardingPage(
      showBackButton: false,
      nextButtonEnabled: _nextEnabled,
      onPressedNextButton: widget.onNext,
      padding: insetsDefault,
      children: [
        DataImporter(
          importer: widget.importer,
          watermarkIcon: Icons.sync,
          titleText: L10n.get.app.migrationPageTitle,
          descriptionText: L10n.get.app.onboardingMigrationPageDescription,
          errorText: L10n.get.app.onboardingMigrationPageError,
          loadingText: L10n.get.app.migrationPageLoading,
          successText: L10n.get.app.migrationPageSuccess,
          feedbackPageTitle: L10n.get.app.migrationPageFeedbackTitle,
          onFinish: (_) => setState(() => _nextEnabled = true),
        ),
      ],
    );
  }
}
