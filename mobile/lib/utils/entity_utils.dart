import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/managers/subscription_manager.dart';
import 'package:adair_flutter_lib/utils/page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/pages/add_catch_journey.dart';
import 'package:mobile/pages/angler_list_page.dart';
import 'package:mobile/pages/anglers_log_pro_page.dart';
import 'package:mobile/pages/bait_category_list_page.dart';
import 'package:mobile/pages/bait_list_page.dart';
import 'package:mobile/pages/body_of_water_list_page.dart';
import 'package:mobile/pages/catch_list_page.dart';
import 'package:mobile/pages/custom_entity_list_page.dart';
import 'package:mobile/pages/method_list_page.dart';
import 'package:mobile/pages/save_angler_page.dart';
import 'package:mobile/pages/save_bait_category_page.dart';
import 'package:mobile/pages/save_bait_page.dart';
import 'package:mobile/pages/save_body_of_water_page.dart';
import 'package:mobile/pages/save_custom_entity_page.dart';
import 'package:mobile/pages/save_method_page.dart';
import 'package:mobile/pages/save_species_page.dart';
import 'package:mobile/pages/save_trip_page.dart';
import 'package:mobile/pages/save_water_clarity_page.dart';
import 'package:mobile/pages/species_list_page.dart';
import 'package:mobile/pages/trip_list_page.dart';
import 'package:mobile/pages/water_clarity_list_page.dart';
import 'package:mobile/user_preference_manager.dart';
import 'package:mobile/utils/widget_utils.dart';
import 'package:mobile/widgets/widget.dart';

import '../pages/gear_list_page.dart';
import '../pages/gps_trail_list_page.dart';
import '../pages/save_gear_page.dart';

@immutable
class EntitySpec {
  final IconData icon;
  final String Function(BuildContext) singularName;
  final String Function(BuildContext) pluralName;
  final Widget Function(BuildContext) listPageBuilder;
  final ContextCallback presentSavePage;
  final bool Function() isTracked;
  final bool canAdd;

  const EntitySpec({
    required this.singularName,
    required this.pluralName,
    required this.icon,
    required this.listPageBuilder,
    required this.presentSavePage,
    required this.isTracked,
    required this.canAdd,
  });
}

var allEntitySpecs = [
  anglersEntitySpec,
  baitCategoriesEntitySpec,
  baitsEntitySpec,
  bodiesOfWaterEntitySpec,
  catchesEntitySpec,
  customFieldsEntitySpec,
  fishingMethodsEntitySpec,
  gearEntitySpec,
  gpsTrailEntitySpec,
  speciesEntitySpec,
  tripsEntitySpec,
  waterClaritiesEntitySpec,
];

var anglersEntitySpec = EntitySpec(
  singularName: (_) => L10n.get.app.entityNameAngler,
  pluralName: (_) => L10n.get.app.entityNameAnglers,
  icon: iconAngler,
  listPageBuilder: (_) => const AnglerListPage(),
  presentSavePage: (context) =>
      _presentSavePage(context, false, const SaveAnglerPage()),
  isTracked: () => UserPreferenceManager.get.isTrackingAnglers,
  canAdd: true,
);

var baitCategoriesEntitySpec = EntitySpec(
  singularName: (_) => L10n.get.app.entityNameBaitCategory,
  pluralName: (_) => L10n.get.app.entityNameBaitCategories,
  icon: iconBaitCategories,
  listPageBuilder: (_) => const BaitCategoryListPage(),
  presentSavePage: (context) =>
      _presentSavePage(context, false, const SaveBaitCategoryPage()),
  isTracked: () => UserPreferenceManager.get.isTrackingBaits,
  canAdd: true,
);

var baitsEntitySpec = EntitySpec(
  singularName: (_) => L10n.get.app.entityNameBait,
  pluralName: (_) => L10n.get.app.entityNameBaits,
  icon: iconBait,
  listPageBuilder: (_) => const BaitListPage(),
  presentSavePage: (context) =>
      _presentSavePage(context, false, const SaveBaitPage()),
  isTracked: () => UserPreferenceManager.get.isTrackingBaits,
  canAdd: true,
);

var bodiesOfWaterEntitySpec = EntitySpec(
  singularName: (_) => L10n.get.app.entityNameBodyOfWater,
  pluralName: (_) => L10n.get.app.entityNameBodiesOfWater,
  icon: iconBodyOfWater,
  listPageBuilder: (_) => const BodyOfWaterListPage(),
  presentSavePage: (context) =>
      _presentSavePage(context, false, const SaveBodyOfWaterPage()),
  isTracked: () => UserPreferenceManager.get.isTrackingFishingSpots,
  canAdd: true,
);

var catchesEntitySpec = EntitySpec(
  singularName: (_) => L10n.get.app.entityNameCatch,
  pluralName: (_) => L10n.get.app.entityNameCatches,
  icon: iconCatch,
  listPageBuilder: (_) => const CatchListPage(),
  presentSavePage: (context) => presentAddCatchJourney(context),
  isTracked: () => UserPreferenceManager.get.isTrackingFishingSpots,
  canAdd: true,
);

var customFieldsEntitySpec = EntitySpec(
  singularName: (_) => L10n.get.app.entityNameCustomField,
  pluralName: (_) => L10n.get.app.entityNameCustomFields,
  icon: iconCustomField,
  listPageBuilder: (_) => const CustomEntityListPage(),
  presentSavePage: (context) =>
      _presentSavePage(context, true, const SaveCustomEntityPage()),
  isTracked: () => true,
  canAdd: true,
);

var fishingMethodsEntitySpec = EntitySpec(
  singularName: (_) => L10n.get.app.entityNameFishingMethod,
  pluralName: (_) => L10n.get.app.entityNameFishingMethods,
  icon: iconMethod,
  listPageBuilder: (_) => const MethodListPage(),
  presentSavePage: (context) =>
      _presentSavePage(context, false, const SaveMethodPage()),
  isTracked: () => UserPreferenceManager.get.isTrackingMethods,
  canAdd: true,
);

var gearEntitySpec = EntitySpec(
  singularName: (_) => L10n.get.app.entityNameGear,
  pluralName: (_) => L10n.get.app.entityNameGear,
  icon: iconGear,
  listPageBuilder: (_) => const GearListPage(),
  presentSavePage: (context) =>
      _presentSavePage(context, false, const SaveGearPage()),
  isTracked: () => UserPreferenceManager.get.isTrackingGear,
  canAdd: true,
);

var gpsTrailEntitySpec = EntitySpec(
  singularName: (_) => L10n.get.app.entityNameGpsTrail,
  pluralName: (_) => L10n.get.app.entityNameGpsTrails,
  icon: iconGpsTrail,
  listPageBuilder: (_) => const GpsTrailListPage(),
  presentSavePage: (context) {
    assert(false, "Save page does not exist for GPS trails");
  },
  isTracked: () => true,
  canAdd: false,
);

var speciesEntitySpec = EntitySpec(
  singularName: (_) => L10n.get.app.entityNameSpecies,
  pluralName: (_) => L10n.get.app.entityNameSpecies,
  icon: iconSpecies,
  listPageBuilder: (_) => const SpeciesListPage(),
  presentSavePage: (context) =>
      _presentSavePage(context, false, const SaveSpeciesPage()),
  isTracked: () => UserPreferenceManager.get.isTrackingSpecies,
  canAdd: true,
);

var tripsEntitySpec = EntitySpec(
  singularName: (_) => L10n.get.app.entityNameTrip,
  pluralName: (_) => L10n.get.app.entityNameTrips,
  icon: iconTrip,
  listPageBuilder: (_) => const TripListPage(),
  presentSavePage: (context) =>
      _presentSavePage(context, false, const SaveTripPage()),
  isTracked: () => true,
  canAdd: true,
);

var waterClaritiesEntitySpec = EntitySpec(
  singularName: (_) => L10n.get.app.entityNameWaterClarity,
  pluralName: (_) => L10n.get.app.entityNameWaterClarities,
  icon: iconWaterClarity,
  listPageBuilder: (_) => const WaterClarityListPage(),
  presentSavePage: (context) =>
      _presentSavePage(context, false, const SaveWaterClarityPage()),
  isTracked: () => UserPreferenceManager.get.isTrackingWaterClarities,
  canAdd: true,
);

void _presentSavePage(BuildContext context, bool isPro, Widget savePage) {
  present(
    context,
    isPro && SubscriptionManager.get.isFree
        ? const AnglersLogProPage()
        : savePage,
  );
}
