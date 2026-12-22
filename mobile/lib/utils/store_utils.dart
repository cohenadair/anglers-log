import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/utils/snack_bar.dart';
import 'package:adair_flutter_lib/wrappers/io_wrapper.dart';
import 'package:adair_flutter_lib/wrappers/url_launcher_wrapper.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';

Future<void> launchStore(BuildContext context) async {
  var launcher = UrlLauncherWrapper.get;

  var url = "itms-apps://apps.apple.com/app/id959989008?action=write-review";
  var error = L10n.get.app.morePageRateErrorApple;
  if (IoWrapper.get.isAndroid) {
    url =
        "https://play.google.com/store/apps/details?id=com.cohenadair.anglerslog";
    error = L10n.get.app.morePageRateErrorAndroid;
  }

  if (await launcher.canLaunch(url)) {
    launcher.launch(url);
  } else if (context.mounted) {
    showErrorSnackBar(context, error);
  }
}
