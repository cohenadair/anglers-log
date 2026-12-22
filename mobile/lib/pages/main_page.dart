import 'dart:async';

import 'package:adair_flutter_lib/adair_flutter_lib_app_config.dart';
import 'package:adair_flutter_lib/managers/app_review_manager.dart';
import 'package:adair_flutter_lib/managers/subscription_manager.dart';
import 'package:adair_flutter_lib/managers/time_manager.dart';
import 'package:adair_flutter_lib/utils/date_time.dart';
import 'package:adair_flutter_lib/utils/log.dart';
import 'package:adair_flutter_lib/utils/page.dart';
import 'package:adair_flutter_lib/utils/string.dart';
import 'package:adair_flutter_lib/wrappers/permission_handler_wrapper.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/backup_restore_manager.dart';
import 'package:mobile/catch_manager.dart';
import 'package:mobile/gps_trail_manager.dart';
import 'package:mobile/notification_manager.dart';
import 'package:mobile/poll_manager.dart';
import 'package:mobile/res/style.dart';
import 'package:mobile/trip_manager.dart';

import '../entity_manager.dart';
import '../model/gen/anglers_log.pb.dart';
import '../pages/catch_list_page.dart';
import '../pages/more_page.dart';
import '../pages/stats_page.dart';
import '../user_preference_manager.dart';
import '../utils/string_utils.dart';
import '../widgets/add_anything_bottom_sheet.dart';
import '../widgets/fishing_spot_map.dart';
import '../widgets/widget.dart';
import 'anglers_log_pro_page.dart';
import 'backup_restore_page.dart';

class MainPage extends StatefulWidget {
  @override
  MainPageState createState() => MainPageState();
}

class MainPageState extends State<MainPage> {
  // Only show the ProPage upsell if the user has created more than this
  // number of trigger-able entities. Does not gate the App Store review
  // request — see _showFeedbackDialogIfNeeded.
  static const _rateDialogEntityThreshold = 3;

  final _log = const Log("MainPage");

  int _currentBarItem = 1; // Default to the "Catches" tab.
  late List<_BarItemModel> _navItems;

  late final StreamSubscription<EntityEvent<Catch>> _catchManagerSub;
  late final StreamSubscription<EntityEvent<Trip>> _tripManagerSub;
  late final StreamSubscription<LocalNotificationType> _notificationManagerSub;

  BackupRestoreManager get _backupRestoreManager =>
      BackupRestoreManager.of(context);

  GpsTrailManager get _gpsTrailManager => GpsTrailManager.of(context);

  late final NotificationManager _notificationManager;

  TripManager get _tripManager => TripManager.of(context);

  NavigatorState get _currentNavState {
    assert(_navItems[_currentBarItem].page?.navigatorKey.currentState != null);
    return _navItems[_currentBarItem].page!.navigatorKey.currentState!;
  }

  @override
  void initState() {
    super.initState();

    // Store in an instance variable so state can be reset when
    // context is no longer available.
    _notificationManager = NotificationManager.of(context);

    _navItems = [
      _BarItemModel(
        page: _NavigatorPage(
          navigatorKey: GlobalKey<NavigatorState>(),
          builder: (context) => FishingSpotMap(showGpsTrailButton: true),
        ),
        iconBuilder: _buildMapIcon,
        titleBuilder: (context) => Strings.of(context).mapPageMenuLabel,
      ),
      _BarItemModel(
        page: _NavigatorPage(
          navigatorKey: GlobalKey<NavigatorState>(),
          builder: (context) => const CatchListPage(),
        ),
        iconBuilder: () => const Icon(iconCatch),
        titleBuilder: (context) => Strings.of(context).entityNameCatches,
      ),
      _BarItemModel(
        iconBuilder: () => const Icon(iconBottomBarAdd),
        titleBuilder: (context) => Strings.of(context).add,
        onTapOverride: () => showAddAnythingBottomSheet(context).then((spec) {
          if (!mounted) {
            return;
          }
          spec?.presentSavePage(context);
        }),
      ),
      _BarItemModel(
        page: _NavigatorPage(
          navigatorKey: GlobalKey<NavigatorState>(),
          builder: (context) => StatsPage(),
        ),
        iconBuilder: () => const Icon(Icons.show_chart),
        titleBuilder: (context) => Strings.of(context).statsPageMenuTitle,
      ),
      _BarItemModel(
        page: _NavigatorPage(
          navigatorKey: GlobalKey<NavigatorState>(),
          builder: (context) => const MorePage(),
        ),
        iconBuilder: _buildMoreIcon,
        titleBuilder: (context) => Strings.of(context).morePageTitle,
      ),
    ];

    _catchManagerSub = CatchManager.get.listen(
      EntityListener<Catch>(
        onAdd: (_) => _showFeedbackDialogIfNeeded(
          hasEnoughActivity:
              CatchManager.get.entityCount >= _rateDialogEntityThreshold,
        ),
      ),
    );
    _tripManagerSub = _tripManager.listen(
      EntityListener<Trip>(
        onAdd: (_) => _showFeedbackDialogIfNeeded(
          hasEnoughActivity:
              _tripManager.entityCount >= _rateDialogEntityThreshold,
        ),
      ),
    );
    _notificationManagerSub = _notificationManager.stream.listen(
      _onLocalNotification,
    );

    _notificationManager.onDidReceiveNotificationResponse = () {
      if (_backupRestoreManager.isBackupRestorePageShowing) {
        return;
      }
      present(context, BackupPage());
    };

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // For users who updated from a non-notification version, or dismissed the
      // initial request, request permission once the main page has finished
      // loading.
      if (UserPreferenceManager.get.autoBackup) {
        await _notificationManager.requestPermission(context);
      }

      // Must be done after page has loaded so we can handle notification
      // interactions.
      _backupRestoreManager.notifySignedOutIfNeeded();
    });
  }

  @override
  void dispose() {
    _catchManagerSub.cancel();
    _tripManagerSub.cancel();
    _notificationManagerSub.cancel();
    _notificationManager.onDidReceiveNotificationResponse = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      // Ensure clicking the Android physical back button closes a pushed
      // page rather than the entire app, if possible.
      onWillPop: () async => !await _currentNavState.maybePop(),
      child: Scaffold(
        // An IndexedStack is an easy way to persist state when switching
        // between pages.
        body: IndexedStack(
          index: _currentBarItem,
          children: _navItems
              .map((data) => data.page ?? const SizedBox())
              .toList(),
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(boxShadow: boxShadowDefault(context)),
          child: BottomNavigationBar(
            selectedItemColor: AdairFlutterLibAppConfig.get.colorAppTheme,
            currentIndex: _currentBarItem,
            type: BottomNavigationBarType.fixed,
            items: _navItems
                .map(
                  (data) => BottomNavigationBarItem(
                    icon: data.iconBuilder(),
                    label: data.titleBuilder(context),
                  ),
                )
                .toList(),
            onTap: (index) {
              if (_navItems[index].onTapOverride != null) {
                _navItems[index].onTapOverride!();
                return;
              }

              if (_currentBarItem == index) {
                // Reset navigation stack if already on the current item.
                _currentNavState.popUntil((r) => r.isFirst);
              } else {
                setState(() => _currentBarItem = index);
              }
            },
          ),
        ),
      ),
    );
  }

  Widget _buildMoreIcon() {
    return StreamBuilder<void>(
      stream: PollManager.get.stream,
      builder: (context, _) => StreamBuilder<void>(
        stream: _backupRestoreManager.progressStream,
        builder: (_, __) {
          return BadgeContainer(
            isBadgeVisible:
                PollManager.get.canVote ||
                _backupRestoreManager.hasLastProgressError,
            child: const Icon(Icons.more_horiz),
          );
        },
      ),
    );
  }

  Widget _buildMapIcon() {
    return StreamBuilder<void>(
      stream: _gpsTrailManager.stream,
      builder: (context, _) => BadgeContainer(
        isBadgeVisible: _gpsTrailManager.hasActiveTrail,
        child: const Icon(Icons.map),
      ),
    );
  }

  void _showFeedbackDialogIfNeeded({required bool hasEnoughActivity}) {
    // Check if ProPage should be shown.
    var didShowProUpsell = false;
    if (hasEnoughActivity &&
        SubscriptionManager.get.isFree &&
        isFrequencyTimerReady(
          timerStartedAt: UserPreferenceManager.get.proTimerStartedAt,
          setTimer: UserPreferenceManager.get.setProTimerStartedAt,
          frequency: Duration.millisecondsPerDay * 7,
        )) {
      UserPreferenceManager.get.setProTimerStartedAt(
        TimeManager.get.currentTimestamp,
      );
      AnglersLogProPage.present(context);
      didShowProUpsell = true;
    }

    // Maybe show system's in-app review dialog. Skipped if the ProPage
    // upsell was just shown, to avoid stacking two prompts for the same
    // event. Unlike the ProPage upsell, this isn't gated by
    // [hasEnoughActivity] — AppReviewManager keeps its own count of
    // qualifying events and decides internally when enough have occurred,
    // so every add must be reported for that count to be accurate.
    AppReviewManager.get.onQualifyingEventOccurred(skip: didShowProUpsell);
  }

  // TODO: Why isn't this done in NotificationManager? For BuildContext (that's no longer needed) maybe?
  Future<void> _onLocalNotification(_) async {
    // iOS throws (UNErrorDomain 2003) when showing a notification the user
    // hasn't authorized. The backup error is still surfaced in-app via
    // BackupRestoreManager.hasLastProgressError, so skipping is safe.
    if (!(await PermissionHandlerWrapper.get.isNotificationGranted)) {
      _log.d("Notification permission not granted; skipping notification");
      return;
    }

    if (!mounted) {
      return;
    }

    try {
      await _notificationManager.show(
        id: NotificationManager.idBackup,
        title: Strings.of(context).notificationErrorBackupTitle,
        body: Strings.of(context).notificationErrorBackupBody,
        details: NotificationDetails(
          android: AndroidNotificationDetails(
            NotificationManager.androidChannelIdBackup,
            Strings.of(context).notificationChannelNameBackup,
            importance: Importance.max,
            priority: Priority.high,
          ),
          // Note that the default values for iOS are sufficient for now.
        ),
      );
    } catch (e) {
      _log.e(e, reason: "Showing backup error notification");
    }
  }
}

class _BarItemModel {
  final _NavigatorPage? page;
  final StringCallback titleBuilder;
  final Widget Function() iconBuilder;

  /// If set, overrides the default behaviour of showing the associated
  /// [Widget].
  final VoidCallback? onTapOverride;

  _BarItemModel({
    this.page,
    required this.titleBuilder,
    required this.iconBuilder,
    this.onTapOverride,
  }) : assert(page != null || onTapOverride != null);
}

// TODO: Popping multiple pages has bad animation - https://github.com/flutter/flutter/issues/59990#issuecomment-697328406

/// A page with its own [Navigator]. Meant to be used in combination with a
/// [BottomNavigationBar] to persist back stack state when switching between
/// tabs.
class _NavigatorPage extends StatelessWidget {
  final GlobalKey<NavigatorState> navigatorKey;
  final Widget Function(BuildContext) builder;

  const _NavigatorPage({required this.navigatorKey, required this.builder});

  @override
  Widget build(BuildContext context) {
    return Navigator(
      key: navigatorKey,
      onGenerateRoute: (settings) =>
          MaterialPageRoute(settings: settings, builder: builder),
    );
  }
}
