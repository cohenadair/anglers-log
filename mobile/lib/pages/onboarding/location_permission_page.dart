import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/res/dimen.dart';
import 'package:adair_flutter_lib/res/theme.dart';
import 'package:adair_flutter_lib/widgets/button.dart';
import 'package:adair_flutter_lib/widgets/watermark_logo.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/utils/widget_utils.dart';

import '../../utils/permission_utils.dart';
import 'onboarding_page.dart';

class LocationPermissionPage extends StatefulWidget {
  final ContextCallback? onNext;

  const LocationPermissionPage({this.onNext});

  @override
  State<LocationPermissionPage> createState() => _LocationPermissionPageState();
}

class _LocationPermissionPageState extends State<LocationPermissionPage> {
  @override
  Widget build(BuildContext context) {
    return OnboardingPage(
      onPressedNextButton: widget.onNext,
      nextButtonEnabled: false,
      children: [
        Container(height: paddingDefault),
        WatermarkLogo(
          icon: Icons.location_on,
          title: L10n.get.app.onboardingJourneyLocationAccessTitle,
        ),
        Container(height: paddingDefault),
        Padding(
          padding: insetsHorizontalDefault,
          child: Text(
            L10n.get.app.onboardingJourneyLocationAccessDescription,
            overflow: TextOverflow.visible,
            textAlign: TextAlign.center,
            style: context.stylePrimary,
          ),
        ),
        Container(height: paddingDefault),
        Align(
          child: Button(
            text: L10n.get.lib.setPermissionButton,
            onPressed: () async {
              await requestLocationPermissionWithResultIfNeeded(context);
              if (context.mounted) {
                widget.onNext?.call(context);
              }
            },
          ),
        ),
        Container(height: paddingDefault),
      ],
    );
  }
}
