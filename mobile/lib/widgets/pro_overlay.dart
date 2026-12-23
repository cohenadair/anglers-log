import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/managers/subscription_manager.dart';
import 'package:adair_flutter_lib/res/dimen.dart';
import 'package:adair_flutter_lib/res/theme.dart';
import 'package:adair_flutter_lib/widgets/button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/pages/anglers_log_pro_page.dart';

class ProOverlay extends StatelessWidget {
  /// A widget available only for pro users.
  final Widget proWidget;
  final String description;

  const ProOverlay({required this.description, required this.proWidget});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<void>(
      stream: SubscriptionManager.get.stream,
      builder: (context, snapshot) =>
          SubscriptionManager.get.isFree ? _buildUpgrade(context) : proWidget,
    );
  }

  Widget _buildUpgrade(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: insetsHorizontalDefault,
          child: Text(description, style: context.stylePrimary),
        ),
        Container(height: paddingDefault),
        Button(
          text: L10n.get.app.proBlurUpgradeButton,
          onPressed: () => AnglersLogProPage.present(context),
        ),
      ],
    );
  }
}
