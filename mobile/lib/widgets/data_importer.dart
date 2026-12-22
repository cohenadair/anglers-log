import 'dart:io';

import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/res/dimen.dart';
import 'package:adair_flutter_lib/widgets/watermark_logo.dart';
import 'package:adair_flutter_lib/wrappers/file_picker_wrapper.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/l10n/l10n_extension.dart';

import '../database/legacy_importer.dart';
import '../pages/feedback_page.dart';
import 'async_feedback.dart';

/// A widget that manages importing legacy data. This widget should be embedded
/// in a [ScrollPage].
class DataImporter extends StatefulWidget {
  /// If non-null, [DataImporter] will render a "start" button that will kick
  /// off importing. If null, a "choose file" button is rendered that allows
  /// users to choose an archive file to import. Once the file is chosen,
  /// importing begins.
  final LegacyImporter? importer;

  final IconData watermarkIcon;
  final String titleText;
  final String descriptionText;
  final String loadingText;
  final String errorText;
  final String successText;
  final String feedbackPageTitle;

  final void Function(bool success)? onFinish;

  const DataImporter({
    this.importer,
    required this.watermarkIcon,
    required this.titleText,
    required this.descriptionText,
    required this.loadingText,
    required this.errorText,
    required this.successText,
    required this.feedbackPageTitle,
    this.onFinish,
  });

  @override
  DataImporterState createState() => DataImporterState();
}

class DataImporterState extends State<DataImporter> {
  var _progressState = AsyncFeedbackState.none;

  String? _importError;
  String? _importErrorDescription;

  FilePickerWrapper get _filePickerWrapper => FilePickerWrapper.get;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Center(
          child: WatermarkLogo(
            icon: widget.watermarkIcon,
            title: widget.titleText,
          ),
        ),
        Container(height: paddingDefault),
        Text(
          widget.descriptionText,
          style: Theme.of(context).textTheme.titleMedium,
          textAlign: TextAlign.center,
        ),
        Container(height: paddingDefault),
        _buildFeedbackWidgets(),
      ],
    );
  }

  Widget _buildFeedbackWidgets() {
    VoidCallback? action;
    if (_progressState != AsyncFeedbackState.loading &&
        widget.importer == null) {
      action = _chooseFile;
    } else if (_progressState == AsyncFeedbackState.none &&
        widget.importer != null) {
      action = () => _startImport(widget.importer!);
    }

    String? description;
    switch (_progressState) {
      case AsyncFeedbackState.none:
        // Nothing to do.
        break;
      case AsyncFeedbackState.loading:
        description = widget.loadingText;
        break;
      case AsyncFeedbackState.error:
        description = widget.errorText;
        break;
      case AsyncFeedbackState.success:
        description = widget.successText;
        break;
    }

    return Center(
      child: AsyncFeedback(
        state: _progressState,
        description: description,
        actionText: widget.importer == null
            ? L10n.get.app.dataImporterChooseFile
            : L10n.get.app.dataImporterStart,
        action: action,
        feedbackPage: FeedbackPage(
          title: widget.feedbackPageTitle,
          error: _importError.toString(),
          warningMessage: L10n.get.app.importPageErrorWarningMessage,
          errorDetails: _importErrorDescription,
        ),
      ),
    );
  }

  void _chooseFile() async {
    var pickerResult = await _filePickerWrapper.pickFiles(
      type: FileType.custom,
      allowedExtensions: ["zip"],
    );

    if (pickerResult == null) {
      _updateImportState(AsyncFeedbackState.none);
      return;
    }

    _startImport(LegacyImporter(File(pickerResult.files.single.path!)));
  }

  void _startImport(LegacyImporter importer) {
    _updateImportState(AsyncFeedbackState.loading);

    // Check to see if there's already been an error. If so, show the error and
    // don't start the importer.
    var legacyResult = widget.importer?.legacyJsonResult;
    if (legacyResult != null && legacyResult.hasError) {
      _handleError(legacyResult.errorCode, legacyResult.errorDescription);
      return;
    }

    importer
        .start()
        .then((_) {
          widget.onFinish?.call(true);
          _updateImportState(AsyncFeedbackState.success);
        })
        .catchError((error, stacktrace) {
          _handleError(error.toString(), stacktrace.toString());
        }, test: (error) => error is LegacyImporterError);
  }

  void _updateImportState(AsyncFeedbackState state) {
    setState(() => _progressState = state);
  }

  void _handleError(dynamic error, dynamic stacktrace) {
    _importError = error?.toString() ?? "Unknown error";
    _importErrorDescription = stacktrace?.toString() ?? "Unknown stacktrace";
    _updateImportState(AsyncFeedbackState.error);
    widget.onFinish?.call(false);
  }
}
