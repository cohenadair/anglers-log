import 'package:adair_flutter_lib/adair_flutter_lib_app_config.dart';
import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/managers/subscription_manager.dart';
import 'package:adair_flutter_lib/pages/scroll_page.dart';
import 'package:adair_flutter_lib/res/dimen.dart';
import 'package:adair_flutter_lib/res/theme.dart';
import 'package:adair_flutter_lib/utils/page.dart';
import 'package:adair_flutter_lib/utils/store.dart';
import 'package:adair_flutter_lib/widgets/min_divider.dart';
import 'package:adair_flutter_lib/widgets/right_chevron_icon.dart';
import 'package:adair_flutter_lib/wrappers/url_launcher_wrapper.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/backup_restore_manager.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/pages/species_counter_page.dart';
import 'package:mobile/poll_manager.dart';
import 'package:mobile/res/gen/custom_icons.dart';
import 'package:mobile/user_preference_manager.dart';
import 'package:mobile/utils/entity_utils.dart';

import '../pages/feedback_page.dart';
import '../pages/fishing_license_list_page.dart';
import '../pages/photos_page.dart';
import '../pages/settings_page.dart';
import '../utils/share_utils.dart';
import '../widgets/list_item.dart';
import '../widgets/widget.dart';
import 'anglers_log_pro_page.dart';
import 'backup_restore_page.dart';
import 'calendar_page.dart';
import 'csv_page.dart';
import 'polls_page.dart';

class MorePage extends StatelessWidget {
  static const _instagramWebUrl =
      "https://www.instagram.com/explore/tags/anglerslogapp/?hl=en";
  static const _instagramAppUrl = "instagram://tag?name=anglerslogapp";
  static const _feedbackBorderWidth = 1.0;

  /// A [GlobalKey] for the feedback row. Used for scrolling to the feedback
  /// row when onboarding users.
  ///
  /// When this value is non-null, the feedback row will be highlighted to
  /// draw the user's attention.
  final GlobalKey? feedbackKey;

  const MorePage({this.feedbackKey});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<void>(
      // Listen for entity tracking changes.
      stream: UserPreferenceManager.get.stream,
      builder: (context, snapshot) {
        return ScrollPage(
          appBar: AppBar(
            title: Text(L10n.get.app.morePageTitle),
            centerTitle: true,
          ),
          children: [
            ...allEntitySpecs.map((spec) {
              if (spec == catchesEntitySpec) {
                // Catches is shown in bottom navigation.
                return const SizedBox();
              }
              return _buildPageItem(
                context,
                icon: spec.icon,
                title: spec.pluralName(context),
                page: spec.listPageBuilder(context),
                isVisible: spec.isTracked(),
              );
            }),
            const MinDivider(),
            _buildPageItem(
              context,
              icon: Icons.format_list_numbered_rtl,
              title: L10n.get.app.speciesCounterPageTitle,
              page: SpeciesCounterPage(),
              isProFeature: true,
            ),
            const MinDivider(),
            _buildPageItem(
              context,
              icon: Icons.calendar_month,
              title: L10n.get.app.calendarPageTitle,
              page: CalendarPage(),
            ),
            _buildPageItem(
              context,
              icon: Icons.photo_library,
              title: L10n.get.app.photosPageMenuLabel,
              page: PhotosPage(),
            ),
            _buildPageItem(
              context,
              icon: Icons.badge,
              title: L10n.get.app.morePageFishingLicenses,
              page: const FishingLicenseListPage(),
              isProFeature: true,
            ),
            const MinDivider(),
            StreamBuilder<void>(
              stream: BackupRestoreManager.get.progressStream,
              builder: (context, snapshot) => _buildPageItem(
                context,
                icon: BackupPage.icon,
                title: L10n.get.app.backupPageTitle,
                showNotificationBadge:
                    BackupRestoreManager.get.hasLastProgressError,
                page: BackupPage(),
                presentPage: true,
              ),
            ),
            _buildPageItem(
              context,
              icon: RestorePage.icon,
              title: L10n.get.app.restorePageTitle,
              page: RestorePage(),
              presentPage: true,
            ),
            _buildPageItem(
              context,
              icon: shareIconData(context),
              title: L10n.get.app.csvPageTitle,
              page: CsvPage(),
              presentPage: true,
            ),
            const MinDivider(),
            _buildPageItem(
              context,
              icon: Icons.poll,
              title: L10n.get.app.pollsPageTitle,
              showNotificationBadge: PollManager.get.canVote,
              page: PollsPage(),
            ),
            _buildPageItem(
              context,
              icon: Icons.stars,
              title: L10n.get.app.morePagePro,
              page: const AnglersLogProPage(),
              presentPage: true,
            ),
            _buildRateAndFeedbackItems(context),
            _buildHashtagItem(
              context,
              icon: CustomIcons.instagram,
              iconColor: context.colorGreyAccent,
              appUrl: _instagramAppUrl,
              webUrl: _instagramWebUrl,
            ),
            const MinDivider(),
            _buildPageItem(
              context,
              icon: Icons.settings,
              title: L10n.get.app.settingsPageTitle,
              page: SettingsPage(),
            ),
          ],
        );
      },
    );
  }

  Widget _buildRateAndFeedbackItems(BuildContext context) {
    var rateItem = _buildPageItem(
      context,
      icon: Icons.star,
      trailing: const OpenInWebIcon(),
      title: L10n.get.lib.rateApp(AdairFlutterLibAppConfig.get.appName),
      onTap: () => openStoreListing(context),
    );

    var feedbackItem = _buildPageItem(
      context,
      icon: Icons.feedback,
      title: L10n.get.app.feedbackPageTitle,
      page: const FeedbackPage(),
      presentPage: true,
    );

    var column = Column(children: [rateItem, feedbackItem]);

    if (feedbackKey == null) {
      return column;
    }

    return Container(
      key: feedbackKey,
      decoration: BoxDecoration(
        border: Border.all(width: _feedbackBorderWidth, color: Colors.green),
      ),
      child: column,
    );
  }

  Widget _buildHashtagItem(
    BuildContext context, {
    required IconData icon,
    Color? iconColor,
    required String appUrl,
    required String webUrl,
  }) {
    return ListItem(
      title: Text(L10n.get.app.hashtag),
      leading: Icon(icon, color: iconColor),
      trailing: const OpenInWebIcon(),
      onTap: () async {
        var urlLauncher = UrlLauncherWrapper.get;
        if (await urlLauncher.canLaunch(appUrl)) {
          urlLauncher.launch(appUrl);
        } else {
          urlLauncher.launch(webUrl);
        }
      },
    );
  }

  Widget _buildPageItem(
    BuildContext context, {
    Key? key,
    required IconData icon,
    required String title,
    Widget? page,
    Widget? trailing,
    VoidCallback? onTap,
    bool presentPage = false,
    bool isVisible = true,
    bool showNotificationBadge = false,
    bool isProFeature = false,
  }) {
    if (!isVisible) {
      return const SizedBox();
    }

    assert(page != null || onTap != null);

    return ListItem(
      key: key,
      title: Text(title),
      leading: GreyAccentIcon(icon),
      trailing: _buildTrailing(
        presentPage: presentPage,
        onTap: onTap,
        showBadge: showNotificationBadge,
        trailing: trailing,
      ),
      onTap: () {
        if (isProFeature && SubscriptionManager.get.isFree) {
          AnglersLogProPage.present(context);
          return;
        }

        if (onTap != null) {
          onTap();
          return;
        }

        if (presentPage) {
          present(context, page!);
        } else {
          push(context, page!);
        }
      },
    );
  }

  Widget _buildTrailing({
    required bool presentPage,
    required VoidCallback? onTap,
    required bool showBadge,
    required Widget? trailing,
  }) {
    return Row(
      children: [
        MyBadge(isVisible: showBadge),
        Container(width: paddingSmall),
        presentPage || onTap != null
            ? (trailing ?? const SizedBox())
            : RightChevronIcon(),
      ],
    );
  }
}
