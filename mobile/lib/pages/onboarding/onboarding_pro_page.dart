import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/managers/subscription_manager.dart';
import 'package:adair_flutter_lib/res/dimen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/pages/anglers_log_pro_page.dart';
import 'package:mobile/utils/widget_utils.dart';

import 'onboarding_page.dart';

class OnboardingProPage extends StatelessWidget {
  final ContextCallback? onNext;

  const OnboardingProPage({this.onNext});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<void>(
      stream: SubscriptionManager.get.stream,
      builder: (context, _) {
        return OnboardingPage(
          showAppBar: false,
          nextButtonText: SubscriptionManager.get.isFree
              ? L10n.get.app.onboardingJourneyNotNow
              : L10n.get.app.finish,
          onPressedNextButton: onNext,
          padding: insetsDefault,
          children: const [AnglersLogProPage(embedsInScrollPage: false)],
        );
      },
    );
  }
}
