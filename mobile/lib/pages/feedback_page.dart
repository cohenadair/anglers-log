import 'package:adair_flutter_lib/pages/feedback_page.dart' as lib;
import 'package:material_ui/material_ui.dart';
import 'package:mobile/local_database_manager.dart';

/// The shared feedback page, with Anglers' Log's database available to attach.
class FeedbackPage extends StatelessWidget {
  /// See [lib.FeedbackPage.title].
  final String? title;

  /// See [lib.FeedbackPage.error].
  final String? error;

  /// See [lib.FeedbackPage.warningMessage].
  final String? warningMessage;

  /// See [lib.FeedbackPage.errorDetails].
  final String? errorDetails;

  const FeedbackPage({
    this.title,
    this.error,
    this.warningMessage,
    this.errorDetails,
  });

  @override
  Widget build(BuildContext context) {
    return lib.FeedbackPage(
      title: title,
      error: error,
      warningMessage: warningMessage,
      errorDetails: errorDetails,
      databasePath: LocalDatabaseManager.get.databasePath(),
    );
  }
}
