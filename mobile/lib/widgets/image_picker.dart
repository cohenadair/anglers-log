import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/res/dimen.dart';
import 'package:adair_flutter_lib/res/theme.dart';
import 'package:adair_flutter_lib/utils/dialog.dart';
import 'package:adair_flutter_lib/utils/page.dart';
import 'package:adair_flutter_lib/widgets/right_chevron_icon.dart';
import 'package:adair_flutter_lib/wrappers/io_wrapper.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/pages/image_picker_page.dart';

import '../res/dimen.dart';
import '../widgets/widget.dart';
import 'button.dart';
import 'safe_image.dart';

/// An input widget that allows selection of one or more photos, as well as
/// taking a photo from the device's camera.
///
/// When used in an input form, consider using [ImageInput], which automatically
/// fetches images from [ImageManager].
class ImagePicker extends StatelessWidget {
  final bool isEnabled;
  final bool isMulti;

  /// The text shown at the top of the input. Defaults to a generic "Photo" or
  /// "Photos" label, depending on [isMulti].
  final String? label;

  final void Function(Set<PickedImage>) onImagesPicked;
  final void Function(PickedImage) onImageDeleted;

  late final List<PickedImage> _currentImages;

  ImagePicker({
    required this.onImagesPicked,
    required this.onImageDeleted,
    this.isEnabled = true,
    this.isMulti = true,
    this.label,
    Set<PickedImage> initialImages = const {},
  }) {
    _currentImages = initialImages.toList();
  }

  @override
  Widget build(BuildContext context) {
    VoidCallback? onTap;
    if (isEnabled) {
      onTap = () async {
        if (IoWrapper.get.isAndroid) {
          var images = await pickImagesOnAndroid(
            context,
            allowMultiple: isMulti,
          );
          if (images != null && images.isNotEmpty && context.mounted) {
            onImagesPicked(
              isMulti ? {..._currentImages, ...images} : images.toSet(),
            );
          }
        } else {
          push(
            context,
            ImagePickerPage(
              allowsMultipleSelection: isMulti,
              onImagesPicked: (_, images) => onImagesPicked(images.toSet()),
            ),
          );
        }
      };
    }

    return EnabledOpacity(
      isEnabled: isEnabled,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: insetsVerticalDefault,
          child: HorizontalSafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: insetsHorizontalDefault,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        label ??
                            (isMulti
                                ? L10n.get.app.inputPhotosLabel
                                : L10n.get.app.inputPhotoLabel),
                        style: context.stylePrimary,
                      ),
                      RightChevronIcon(),
                    ],
                  ),
                ),
                _buildThumbnails(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildThumbnails() {
    if (_currentImages.isEmpty) {
      return const SizedBox();
    }

    return Container(
      padding: insetsTopSmall,
      constraints: const BoxConstraints(maxHeight: galleryMaxThumbSize),
      child: ListView.separated(
        physics: isEnabled ? null : const NeverScrollableScrollPhysics(),
        scrollDirection: Axis.horizontal,
        itemCount: _currentImages.length,
        itemBuilder: (context, i) {
          var image = _currentImages[i];
          var leftPadding = i == 0 ? paddingDefault : 0.0;
          var rightPadding = i == _currentImages.length - 1
              ? paddingDefault
              : 0.0;
          return Container(
            padding: EdgeInsets.only(left: leftPadding, right: rightPadding),
            width: galleryMaxThumbSize + leftPadding + rightPadding,
            child: ClipRRect(
              borderRadius: const BorderRadius.all(
                Radius.circular(floatingCornerRadius),
              ),
              child: _buildImage(context, image),
            ),
          );
        },
        separatorBuilder: (context, i) => Container(width: gallerySpacing),
      ),
    );
  }

  Widget _buildImage(BuildContext context, PickedImage image) {
    return Stack(
      fit: StackFit.expand,
      children: [
        image.thumbData == null
            ? SafeImage.file(image.originalFile!, fit: BoxFit.cover)
            : SafeImage.memory(image.thumbData!, fit: BoxFit.cover),
        Align(
          alignment: Alignment.topRight,
          child: FloatingButton.smallIcon(
            padding: insetsSmall,
            icon: Icons.close,
            onPressed: () {
              showDeleteDialog(
                context: context,
                description: Text(L10n.get.app.imagePickerConfirmDelete),
                onDelete: () => onImageDeleted(image),
              );
            },
          ),
        ),
      ],
    );
  }
}
