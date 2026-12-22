import 'package:adair_flutter_lib/wrappers/io_wrapper.dart';
import 'package:adair_flutter_lib/wrappers/share_wrapper.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/image_manager.dart';
import 'package:quiver/strings.dart';
import 'package:share_plus/share_plus.dart';

import '../../utils/string_utils.dart';

IconData shareIconData(BuildContext context) {
  return IoWrapper.get.isAndroid ? Icons.share : Icons.ios_share;
}

Future<void> share(
  BuildContext context,
  List<String> imageNames,
  Rect? buttonPos, {
  String? text,
}) {
  var imageManager = ImageManager.of(context);

  var hashtag = IoWrapper.get.isAndroid
      ? Strings.of(context).shareTextAndroid
      : Strings.of(context).shareTextApple;
  var shareText = "${isEmpty(text) ? "" : "$text\n\n"}$hashtag";

  return ShareWrapper.get.share(
    ShareParams(
      text: shareText,
      files: imageNames.isEmpty ? null : imageManager.imageXFiles(imageNames),
      sharePositionOrigin: buttonPos,
    ),
  );
}
