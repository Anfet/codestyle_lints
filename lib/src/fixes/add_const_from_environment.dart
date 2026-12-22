import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';

/// Puts `const` before a `fromEnvironment` or `hasEnvironment` call reported by `const_from_environment`.
///
/// The correction is offered only when every argument is a literal or a `const` variable, so the call can be
/// constant. A call with another argument has no correction.
class AddConstFromEnvironment extends ResolvedCorrectionProducer {
  static const _kind = FixKind('codestyle_lints.fix.addConstFromEnvironment', DartFixKindPriority.standard, "Add 'const'");

  AddConstFromEnvironment({required super.context});

  @override
  CorrectionApplicability get applicability => CorrectionApplicability.singleLocation;

  @override
  FixKind get fixKind => _kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final call = node.thisOrAncestorMatching((ancestor) => ancestor is MethodInvocation || ancestor is InstanceCreationExpression);
    final arguments = switch (call) {
      MethodInvocation(:final argumentList) => argumentList,
      InstanceCreationExpression(:final argumentList) => argumentList,
      _ => null,
    };
    if (call == null || arguments == null || !arguments.arguments.every(_isConstantArgument)) {
      return;
    }

    await builder.addDartFileEdit(file, (builder) => builder.addSimpleInsertion(call.offset, 'const '));
  }
}

/// Whether the value of [argument] is a string, int or bool literal, or a reference to a `const` variable.
bool _isConstantArgument(Argument argument) {
  final value = argument.argumentExpression;
  final element = switch (value) {
    SimpleIdentifier(:final element) => element,
    PrefixedIdentifier(:final identifier) => identifier.element,
    _ => null,
  };
  final variable = element is PropertyAccessorElement ? element.variable : element;
  if (variable is VariableElement && variable.isConst) {
    return true;
  }
  return value is SimpleStringLiteral || value is IntegerLiteral || value is BooleanLiteral;
}
