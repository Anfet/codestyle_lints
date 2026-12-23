import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/source/source_range.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';

import '../callback_alias.dart';

/// Replaces the function type reported by `prefer_callback_alias` with the alias, and imports
/// `package:flutter/foundation.dart` when the alias is not visible in the file.
class UseCallbackAlias extends ResolvedCorrectionProducer {
  static const _kind = FixKind('codestyle_lints.fix.useCallbackAlias', DartFixKindPriority.standard, 'Use the callback alias');

  UseCallbackAlias({required super.context});

  @override
  CorrectionApplicability get applicability => CorrectionApplicability.singleLocation;

  @override
  FixKind get fixKind => _kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final type = node.thisOrAncestorOfType<GenericFunctionType>();
    final alias = type == null ? null : callbackAlias(type);
    if (type == null || alias == null) {
      return;
    }
    final visible = unitResult.libraryFragment.scope.lookup(alias).getter != null;
    await builder.addDartFileEdit(file, (builder) {
      if (!visible) {
        builder.importLibraryElement(Uri.parse('package:flutter/foundation.dart'));
      }
      builder.addSimpleReplacement(SourceRange(type.offset, type.length), type.question == null ? alias : '$alias?');
    });
  }
}
