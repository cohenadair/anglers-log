import 'package:adair_flutter_lib/l10n/l10n.dart';
import 'package:adair_flutter_lib/widgets/min_divider.dart';
import 'package:material_ui/material_ui.dart';

import '../model/gen/anglers_log.pb.dart';
import '../utils/protobuf_utils.dart';
import '../widgets/input_controller.dart';
import '../widgets/input_type.dart';

/// A simple structure for storing build information for a form's input fields.
class Field {
  final Id id;

  /// Returns user-visible label text. This is required for displaying this
  /// input in the list of available inputs in an [EditableFormPage]. If the
  /// [Field] does not belong to an [EditableFormPage], this value can be
  /// null.
  final String? name;

  final String? description;

  /// Whether the input can be removed from the associated form. Defaults to
  /// `true`.
  final bool isRemovable;

  /// A function that builds a "fake" field; for example, a widget that isn't
  /// actually an input field, like a [MinDivider].
  final Widget Function(BuildContext)? fakeBuilder;

  final InputController controller;

  /// True if the [Widget] associated with this [Field] is currently showing
  /// in the form; false otherwise. This value may be updated when used in an
  /// [EditableFormPage].
  bool isShowing;

  Field({
    required this.id,
    required this.controller,
    this.name,
    String? description,
    this.isShowing = true,
    this.isRemovable = true,
  }) : fakeBuilder = null,
       // Fields without a description and not removable are, by definition,
       // required. Indicate this is the case in the user-facing description.
       description = description == null && !isRemovable
           ? L10n.get.lib.inputGenericRequired
           : description;

  Field.fromCustomEntity(CustomEntity entity)
    : id = entity.id,
      controller = inputTypeController(entity.type),
      name = entity.name,
      description = entity.description,
      isShowing = true,
      isRemovable = true,
      fakeBuilder = null;

  Field.fake({required Widget Function(BuildContext) builder, Id? id})
    : id = id ?? randomId(),
      controller = InputController(),
      name = null,
      description = null,
      isShowing = true,
      isRemovable = true,
      fakeBuilder = builder;

  bool get isFake => fakeBuilder != null;
}
