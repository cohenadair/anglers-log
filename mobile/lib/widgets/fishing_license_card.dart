import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/res/dimen.dart';
import 'package:adair_flutter_lib/utils/dialog.dart';
import 'package:adair_flutter_lib/utils/page.dart';
import 'package:material_ui/material_ui.dart';

import '../fishing_license_manager.dart';
import '../model/gen/anglers_log.pb.dart';
import '../pages/form_page.dart';
import '../pages/save_fishing_license_page.dart';
import '../res/dimen.dart';
import '../utils/string_utils.dart';
import 'floating_container.dart';
import 'photo.dart';

/// A card showing the name and the front and back photos of a
/// [FishingLicense]. Tapping a photo opens a full screen viewer, where the
/// user can swipe between the front and back photos.
class FishingLicenseCard extends StatelessWidget {
  static const _photoAspectRatio = 1.6;
  static const _labelBackgroundAlpha = 0.6;
  static const _photoCount = 2;

  final FishingLicense license;

  const FishingLicenseCard(this.license);

  FishingLicenseManager get _manager => FishingLicenseManager.get;

  @override
  Widget build(BuildContext context) {
    return FloatingContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(context),
          Padding(
            padding: insetsHorizontalDefaultBottomDefault,
            child: _buildPhotos(context),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Padding(
            padding: insetsLeftDefault + insetsVerticalDefault,
            child: Text(
              _manager.displayName(context, license),
              style: Theme.of(context).textTheme.titleMedium,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        _buildMenu(context),
      ],
    );
  }

  Widget _buildMenu(BuildContext context) {
    // The padding is part of the button's child so the tap target stays large.
    // The icon's glyph has its own side padding, so the right padding is
    // smaller to put the visible dots [paddingDefault] from the card's edge,
    // like the app bar's add button.
    return PopupMenuButton<VoidCallback>(
      padding: insetsZero,
      child: Padding(
        padding: insetsLeftDefault + insetsVerticalDefault + insetsRightSmall,
        child: const Icon(FormPage.moreMenuIcon),
      ),
      onSelected: (action) => action(),
      itemBuilder: (context) => [
        PopupMenuItem(
          value: () => present(context, SaveFishingLicensePage.edit(license)),
          child: Text(Strings.of(context).edit),
        ),
        PopupMenuItem(
          value: () => showDeleteDialog(
            context: context,
            description: Text(_manager.deleteMessage(context, license)),
            onDelete: () => _manager.delete(license.id),
          ),
          child: Text(L10n.get.lib.delete),
        ),
      ],
    );
  }

  Widget _buildPhotos(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        var width = (constraints.maxWidth - paddingDefault) / _photoCount;
        var height = width / _photoAspectRatio;

        return Row(
          children: [
            _buildPhoto(
              context,
              fileName: license.frontImageName,
              label: Strings.of(context).fishingLicenseCardFront,
              width: width,
              height: height,
            ),
            const SizedBox(width: paddingDefault),
            _buildPhoto(
              context,
              fileName: license.backImageName,
              label: Strings.of(context).fishingLicenseCardBack,
              width: width,
              height: height,
            ),
          ],
        );
      },
    );
  }

  Widget _buildPhoto(
    BuildContext context, {
    required String fileName,
    required String label,
    required double width,
    required double height,
  }) {
    Widget photo;
    if (fileName.isEmpty) {
      photo = _buildMissingPhoto(context, width: width, height: height);
    } else {
      // Sized explicitly, because Photo is empty while loading or if the file
      // is missing, which would collapse the row and hide the label.
      photo = SizedBox(
        width: width,
        height: height,
        child: Photo(
          fileName: fileName,
          width: width,
          height: height,
          galleryImages: _manager.imageNames(license),
          showPlaceholder: false,
        ),
      );
    }

    return ClipRRect(
      borderRadius: defaultBorderRadius,
      child: Stack(
        children: [
          photo,
          Positioned(
            left: paddingSmall,
            bottom: paddingSmall,
            child: _buildLabel(context, label),
          ),
        ],
      ),
    );
  }

  Widget _buildMissingPhoto(
    BuildContext context, {
    required double width,
    required double height,
  }) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        border: Border.all(color: Theme.of(context).dividerColor),
        borderRadius: defaultBorderRadius,
      ),
      alignment: Alignment.center,
      child: Text(
        Strings.of(context).fishingLicenseCardNoPhoto,
        style: Theme.of(context).textTheme.bodySmall,
      ),
    );
  }

  Widget _buildLabel(BuildContext context, String label) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: _labelBackgroundAlpha),
        borderRadius: defaultBorderRadius,
      ),
      child: Padding(
        padding: insetsHorizontalSmall + insetsTiny,
        child: Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.labelSmall?.copyWith(color: Colors.white),
        ),
      ),
    );
  }
}
