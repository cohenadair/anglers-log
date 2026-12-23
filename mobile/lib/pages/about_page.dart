import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/pages/scroll_page.dart';
import 'package:adair_flutter_lib/res/dimen.dart';
import 'package:adair_flutter_lib/res/theme.dart';
import 'package:adair_flutter_lib/utils/page.dart';
import 'package:adair_flutter_lib/utils/string.dart';
import 'package:adair_flutter_lib/widgets/app_version.dart';
import 'package:adair_flutter_lib/widgets/right_chevron_icon.dart';
import 'package:adair_flutter_lib/wrappers/url_launcher_wrapper.dart';
import 'package:flutter_linkify/flutter_linkify.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/widgets/list_item.dart';

import '../widgets/widget.dart';

class AboutPage extends StatelessWidget {
  static const _urlPrivacy =
      "https://anglerslog.ca/privacy/2.0/privacy-policy%s.html";

  const AboutPage();

  @override
  Widget build(BuildContext context) {
    return ScrollPage(
      appBar: AppBar(),
      children: [
        AppVersion(inListTile: true, style: context.styleSecondary),
        ListItem(
          title: Text(L10n.get.app.aboutPagePrivacy),
          trailing: const OpenInWebIcon(),
          onTap: () {
            var languageCode = Localizations.localeOf(context).languageCode;
            UrlLauncherWrapper.get.launch(
              format(_urlPrivacy, [
                languageCode != "en" ? "-$languageCode" : "",
              ]),
            );
          },
        ),
        _buildWorldTides(context),
      ],
    );
  }

  Widget _buildWorldTides(BuildContext context) {
    return ListItem(
      title: Text(L10n.get.app.aboutPageWorldTides),
      trailing: RightChevronIcon(),
      onTap: () => push(
        context,
        ScrollPage(
          appBar: AppBar(),
          padding: insetsDefault,
          children: [
            Linkify(
              text: L10n.get.app.aboutPageWorldTidePrivacy,
              style: context.stylePrimary,
              linkStyle: context.styleHyperlink,
              onOpen: (link) => UrlLauncherWrapper.get.launch(link.url),
            ),
          ],
        ),
      ),
    );
  }
}
