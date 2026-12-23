import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/source/source_range.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';

import '../flex.dart';

/// Replaces the equal gap widgets reported by `prefer_flex_spacing` with `spacing`. No fix is offered when a comment stands
/// in front of a gap, because removing the gap would remove the comment.
class UseFlexSpacing extends ResolvedCorrectionProducer {
  static const _kind = FixKind('codestyle_lints.fix.useFlexSpacing', DartFixKindPriority.standard, "Use 'spacing'");

  UseFlexSpacing({required super.context});

  @override
  CorrectionApplicability get applicability => CorrectionApplicability.singleLocation;

  @override
  FixKind get fixKind => _kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final creation = node.thisOrAncestorOfType<InstanceCreationExpression>();
    final size = creation == null ? null : uniformGap(creation);
    if (creation == null || size == null) {
      return;
    }
    final argument = flexArgument(creation, 'children')!;
    final elements = flexChildren(creation)!.elements;
    final gaps = [for (var i = 1; i < elements.length; i += 2) i];
    if (gaps.any((i) => elements[i].beginToken.precedingComments != null)) {
      return;
    }
    await builder.addDartFileEdit(file, (builder) {
      builder.addSimpleInsertion(argument.offset, 'spacing: ${size.toSource()}, ');
      for (final i in gaps) {
        builder.addDeletion(SourceRange(elements[i - 1].end, elements[i].end - elements[i - 1].end));
      }
    });
  }
}
