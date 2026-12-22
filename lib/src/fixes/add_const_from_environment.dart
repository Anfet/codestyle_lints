import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/source/source_range.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';

/// Puts `const` before a `fromEnvironment` or `hasEnvironment` call reported by `const_from_environment`.
///
/// The correction is offered only when the call can be constant, so when every argument is a constant. A call with
/// another argument has no correction. `const` takes the place of a `new` keyword.
class AddConstFromEnvironment extends ResolvedCorrectionProducer {
  static const _kind = FixKind('codestyle_lints.fix.addConstFromEnvironment', DartFixKindPriority.standard, "Add 'const'");

  AddConstFromEnvironment({required super.context});

  @override
  CorrectionApplicability get applicability => CorrectionApplicability.singleLocation;

  @override
  FixKind get fixKind => _kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final call = node.thisOrAncestorMatching(
      (ancestor) => ancestor is InstanceCreationExpression || ancestor is DotShorthandConstructorInvocation,
    );
    if (call is! Expression || !call.canBeConst) {
      return;
    }

    final keyword = call is InstanceCreationExpression ? call.keyword : null;
    await builder.addDartFileEdit(file, (builder) {
      if (keyword == null) {
        builder.addSimpleInsertion(call.offset, 'const ');
      } else {
        builder.addSimpleReplacement(SourceRange(keyword.offset, keyword.length), 'const');
      }
    });
  }
}
