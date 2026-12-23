import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/res/dimen.dart';
import 'package:adair_flutter_lib/res/theme.dart';
import 'package:adair_flutter_lib/widgets/watermark_logo.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/pages/onboarding/onboarding_page.dart';

class TranslationWarningPage extends StatelessWidget {
  final VoidCallback onFinished;

  const TranslationWarningPage({required this.onFinished});

  @override
  Widget build(BuildContext context) {
    return OnboardingPage(
      showAppBar: true,
      showBackButton: false,
      nextButtonText: L10n.get.lib.ok,
      onPressedNextButton: (_) => onFinished(),
      children: [
        WatermarkLogo(
          title: L10n.get.app.translationWarningPageTitle,
          icon: Icons.translate,
        ),
        Container(height: paddingLarge),
        Padding(
          padding: insetsHorizontalDefault,
          child: Text(
            L10n.get.app.translationWarningPageDescription,
            textAlign: TextAlign.center,
            style: context.stylePrimary,
          ),
        ),
        Container(height: paddingDefault),
      ],
    );
  }
}
