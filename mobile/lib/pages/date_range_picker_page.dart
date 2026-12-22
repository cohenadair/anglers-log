import 'dart:async';

import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/managers/time_manager.dart';
import 'package:adair_flutter_lib/model/gen/adair_flutter_lib.pb.dart';
import 'package:adair_flutter_lib/utils/date_range.dart';
import 'package:fixnum/fixnum.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';

import '../pages/picker_page.dart';

/// A [ListPicker] wrapper widget for selecting a date range, such as the
/// "Last 7 days" or "This week" from a list.
class DateRangePickerPage extends StatefulWidget {
  final DateRange initialValue;
  final void Function(DateRange) onDateRangePicked;

  const DateRangePickerPage({
    required this.initialValue,
    required this.onDateRangePicked,
  });

  @override
  DateRangePickerPageState createState() => DateRangePickerPageState();
}

class DateRangePickerPageState extends State<DateRangePickerPage> {
  DateRange _customDateRange = DateRange(period: DateRange_Period.custom);

  @override
  void initState() {
    super.initState();

    if (widget.initialValue.period == DateRange_Period.custom) {
      _customDateRange = widget.initialValue;
    }
  }

  @override
  Widget build(BuildContext context) {
    return PickerPage<DateRange>.single(
      title: Text(L10n.get.app.pickerTitleDateRange),
      initialValue: widget.initialValue,
      onFinishedPicking: (_, dateRange) => widget.onDateRangePicked(dateRange),
      allItem: _buildItem(DateRange_Period.allDates),
      itemBuilder: () => [
        _buildItem(DateRange_Period.today),
        _buildItem(DateRange_Period.yesterday),
        PickerPageItem.divider(),
        _buildItem(DateRange_Period.thisWeek),
        _buildItem(DateRange_Period.thisMonth),
        _buildItem(DateRange_Period.thisYear),
        PickerPageItem.divider(),
        _buildItem(DateRange_Period.lastWeek),
        _buildItem(DateRange_Period.lastMonth),
        _buildItem(DateRange_Period.lastYear),
        PickerPageItem.divider(),
        _buildItem(DateRange_Period.last7Days),
        _buildItem(DateRange_Period.last14Days),
        _buildItem(DateRange_Period.last30Days),
        _buildItem(DateRange_Period.last60Days),
        _buildItem(DateRange_Period.last12Months),
        PickerPageItem.divider(),
        PickerPageItem<DateRange>(
          isFinishedOnTap: false,
          title: _customDateRange.displayName,
          onTap: () => _onTapCustom(context),
          value: _customDateRange,
        ),
      ],
    );
  }

  PickerPageItem<DateRange> _buildItem(DateRange_Period period) {
    var value = DateRange()..period = period;
    return PickerPageItem<DateRange>(title: value.displayName, value: value);
  }

  Future<void> _onTapCustom(BuildContext context) async {
    var now = TimeManager.get.currentDateTime;

    var pickedRange = await showDateRangePicker(
      context: context,
      initialDateRange: DateTimeRange(
        start: _customDateRange.startDate,
        end: _customDateRange.endDate,
      ),
      firstDate: DateTime.fromMillisecondsSinceEpoch(0),
      lastDate: now,
      currentDate: now,
      confirmText: L10n.get.lib.ok.toUpperCase(),
      cancelText: L10n.get.lib.cancel.toUpperCase(),
      initialEntryMode: DatePickerEntryMode.input,
    );

    if (pickedRange == null) {
      return;
    }

    // Include the entire selected end day (up to its last millisecond) so
    // stats filtering (inclusive `timestamp <= endMs`) captures everything
    // logged that day, while keeping the same calendar date for display
    // purposes. If that pushes the end time into the future, clamp it to
    // "now".
    var endDate = pickedRange.end
        .add(const Duration(days: 1))
        .subtract(const Duration(milliseconds: 1));
    if (endDate.isAfter(now)) {
      endDate = now;
    }

    widget.onDateRangePicked(
      DateRange()
        ..period = DateRange_Period.custom
        ..startTimestamp = Int64(pickedRange.start.millisecondsSinceEpoch)
        ..endTimestamp = Int64(endDate.millisecondsSinceEpoch)
        ..timeZone = TimeManager.get.currentTimeZone,
    );
  }
}
