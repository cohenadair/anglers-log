import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/res/dimen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';
import 'package:mobile/widgets/tide_chart.dart';
import 'package:quiver/strings.dart';

import '../model/gen/anglers_log.pb.dart';
import '../utils/protobuf_utils.dart';
import 'list_item.dart';
import 'widget.dart';

/// Displays a read-only [Tide], either as a chart if the day's heights are
/// known, or as a summary of the current tide and extremes.
class TideDetails extends StatelessWidget {
  final Tide tide;

  const TideDetails(this.tide);

  @override
  Widget build(BuildContext context) {
    if (tide.daysHeights.isNotEmpty) {
      return Padding(padding: insetsDefault, child: TideChart(tide));
    }

    var current = tide.currentDisplayValue(context, useChipName: true);
    var extremes = tide.extremesDisplayValue(context);

    // No information to show.
    if (isEmpty(current) && isEmpty(extremes)) {
      return const SizedBox();
    }

    var title = isEmpty(current) ? L10n.get.app.catchFieldTide : current;

    return ListItem(
      leading: const GreyAccentIcon(Icons.waves),
      title: isEmpty(title) ? null : Text(title),
      subtitle: isEmpty(extremes)
          ? null
          : Text(extremes, overflow: TextOverflow.visible),
    );
  }
}
