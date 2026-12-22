import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/res/dimen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';

import '../fishing_license_manager.dart';
import '../model/gen/anglers_log.pb.dart';
import '../pages/manageable_list_page.dart';
import '../res/dimen.dart';
import 'photo.dart';

/// The content of a list item showing the name and the front and back photos of
/// a [FishingLicense]. Tapping a photo opens a full screen viewer, where the
/// user can swipe between the front and back photos.
///
/// Meant to be used as the child of a [ManageableListPageItemModel], which
/// adds the item's padding.
class FishingLicenseListItem extends StatelessWidget {
  static const _photoAspectRatio = 1.6;
  static const _labelBackgroundAlpha = 0.6;
  static const _photoCount = 2;

  final FishingLicense license;

  const FishingLicenseListItem(this.license);

  FishingLicenseManager get _manager => FishingLicenseManager.get;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildName(context),
        const SizedBox(height: paddingDefault),
        _buildPhotos(context),
      ],
    );
  }

  Widget _buildName(BuildContext context) {
    return Text(
      _manager.displayName(context, license),
      style: Theme.of(context).textTheme.titleMedium,
      overflow: TextOverflow.ellipsis,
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
              label: L10n.get.app.fishingLicenseCardFront,
              width: width,
              height: height,
            ),
            const SizedBox(width: paddingDefault),
            _buildPhoto(
              context,
              fileName: license.backImageName,
              label: L10n.get.app.fishingLicenseCardBack,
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
        L10n.get.app.fishingLicenseCardNoPhoto,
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
