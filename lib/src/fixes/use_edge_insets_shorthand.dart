import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/source/source_range.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';

import '../edge_insets_shorthand.dart';

/// Replaces the `EdgeInsets.fromLTRB` creation reported by `prefer_edge_insets_symmetric_or_only` with the shorthand from
/// `edgeInsetsShorthand`. The `const` keyword is kept because the shorthand is built with it.
class UseEdgeInsetsShorthand extends ResolvedCorrectionProducer {
  static const _kind = FixKind(
    'codestyle_lints.fix.useEdgeInsetsShorthand',
    DartFixKindPriority.standard,
    'Use the EdgeInsets shorthand',
  );

  UseEdgeInsetsShorthand({required super.context});

  @override
  CorrectionApplicability get applicability => CorrectionApplicability.singleLocation;

  @override
  FixKind get fixKind => _kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final creation = node.thisOrAncestorOfType<InstanceCreationExpression>();
    final replacement = creation == null ? null : edgeInsetsShorthand(creation);
    if (creation == null || replacement == null) {
      return;
    }
    await builder.addDartFileEdit(file, (builder) {
      builder.addSimpleReplacement(SourceRange(creation.offset, creation.length), replacement);
    });
  }
}
