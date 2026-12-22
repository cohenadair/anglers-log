import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/utils/page.dart';
import 'package:adair_flutter_lib/wrappers/io_wrapper.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';

import '../fishing_spot_manager.dart';
import '../model/gen/anglers_log.pb.dart';
import '../pages/image_picker_page.dart';
import '../pages/save_catch_page.dart';
import '../pages/species_list_page.dart';
import '../user_preference_manager.dart';
import '../utils/protobuf_utils.dart';
import '../widgets/fishing_spot_map.dart';
import '../widgets/input_controller.dart';
import 'manageable_list_page.dart';

/// A workflow (journey) for adding a [Catch].
class AddCatchJourney extends StatefulWidget {
  /// An ID of a [FishingSpot] to be used for the catch added.
  final FishingSpot? fishingSpot;

  /// Images to pre-populate the journey with. On Android these are picked
  /// before the journey is pushed; on iOS this is always empty and images
  /// are picked inside the journey via [ImagePickerPage].
  final List<PickedImage> images;

  const AddCatchJourney({this.fishingSpot, this.images = const []});

  @override
  AddCatchJourneyState createState() => AddCatchJourneyState();
}

class AddCatchJourneyState extends State<AddCatchJourney> {
  final _fishingSpotController = InputController<FishingSpot>();

  late List<PickedImage> _images;
  Set<Species> _species = {};

  bool get _isFishingSpotPrePicked => widget.fishingSpot != null;

  @override
  void initState() {
    super.initState();
    _fishingSpotController.value = widget.fishingSpot;
    _images = List.of(widget.images);
    _setFishingSpotFromImages(_images);
  }

  @override
  Widget build(BuildContext context) {
    return Navigator(
      onGenerateRoute: (_) => MaterialPageRoute(
        builder: (context) {
          if (!IoWrapper.get.isAndroid &&
              UserPreferenceManager.get.isTrackingImages) {
            return _buildImagePicker(context);
          }
          return _buildSpeciesPicker(context, true);
        },
      ),
    );
  }

  Widget _buildCloseButton(BuildContext navContext) {
    // Custom close button is required here because a nested
    // Navigator is used and this route is the initial route, which
    // has nowhere to go back to.
    return IconButton(
      icon: const Icon(Icons.close),
      onPressed: () => Navigator.of(context).pop(),
    );
  }

  Widget _buildImagePicker(BuildContext navContext) {
    return ImagePickerPage(
      actionText: L10n.get.app.next,
      requiresPick: false,
      popsOnFinish: false,
      backInvokesOnImagesPicked: false,
      onImagesPicked: (context, images) {
        _images = images;
        _setFishingSpotFromImages(_images);
        push(navContext, _buildSpeciesPicker(navContext, false));
      },
      appBarLeading: _buildCloseButton(navContext),
    );
  }

  void _setFishingSpotFromImages(List<PickedImage> images) {
    if (!UserPreferenceManager.get.isTrackingFishingSpots ||
        _isFishingSpotPrePicked) {
      return;
    }

    for (var image in images) {
      if (image.latLng == null) {
        continue;
      }

      var existingSpot = FishingSpotManager.get.withinPreferenceRadius(
        image.latLng,
      );

      _fishingSpotController.value =
          existingSpot ??
          (FishingSpot()
            ..id = randomId()
            ..lat = image.latLng!.lat
            ..lng = image.latLng!.lng);

      // Use the location of the first image that has one.
      break;
    }
  }

  Widget _buildSpeciesPicker(BuildContext navContext, bool isInitialPage) {
    return SpeciesListPage(
      pickerSettings: ManageableListPagePickerSettings<Species>(
        onPicked: (context, species) {
          _species = species;

          // If the fishing spot already exists in the database, skip
          // the fishing spot picker page.
          var exists = FishingSpotManager.get.entityExists(
            _fishingSpotController.value?.id,
          );

          if (exists || !UserPreferenceManager.get.isTrackingFishingSpots) {
            push(navContext, _buildSaveCatchPage(navContext));
          } else {
            push(navContext, _buildFishingSpotPicker(navContext));
          }

          return false;
        },
        isRequired: true,
        finishText: L10n.get.app.next,
      ),
      appBarLeading: isInitialPage ? _buildCloseButton(navContext) : null,
    );
  }

  Widget _buildFishingSpotPicker(BuildContext navContext) {
    return FishingSpotMap(
      pickerSettings: FishingSpotMapPickerSettings(
        controller: _fishingSpotController,
        onNext: () => push(navContext, _buildSaveCatchPage(navContext)),
      ),
    );
  }

  Widget _buildSaveCatchPage(BuildContext navContext) {
    return SaveCatchPage(
      images: _images,
      speciesIds: _species.map((e) => e.id).toSet(),
      fishingSpot: _fishingSpotController.value,
      popOverride: () => Navigator.of(context).pop(),
    );
  }
}

/// Presents [AddCatchJourney]. On Android with image tracking enabled, shows
/// the image source sheet first and only opens the journey after images are
/// picked. If the sheet is dismissed, nothing is presented.
Future<void> presentAddCatchJourney(
  BuildContext context, {
  FishingSpot? fishingSpot,
}) async {
  var images = <PickedImage>[];

  if (IoWrapper.get.isAndroid && UserPreferenceManager.get.isTrackingImages) {
    var picked = await pickImagesOnAndroid(context, showNoPhotoOption: true);
    if (picked == null || !context.mounted) {
      return;
    }
    images = picked;
  }

  present(context, AddCatchJourney(images: images, fishingSpot: fishingSpot));
}
