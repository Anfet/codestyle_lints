import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';

import '../settings.dart';

/// `unawaited` of `dart:async` drops the error of its future, so the error must be decided on: ignored with `ignore()`, or
/// handled with `catchError`, `onError` or `then(..., onError: ...)`.
///
/// The rule is opt-in: it runs only when the project lists it under `codestyle_lints: enable:`. The advice sits on the name
/// `unawaited` of a call of the function of `dart:async`, found by its element, so an import with a prefix and a re-export
/// are reported too, and a function of another library with the same name is not. A call whose argument already handles
/// the error is not reported; `whenComplete` does not handle it. There is no quick fix: `ignore()` would lose an error that
/// reaches the crash reporting.
class AvoidUnhandledUnawaited extends AnalysisRule {
  static const LintCode code = LintCode(
    'avoid_unhandled_unawaited',
    'Decide what happens to the error of this unawaited future.',
    correctionMessage: "Try future.ignore() when the error doesn't matter, or handle it with catchError and a log.",
    severity: DiagnosticSeverity.INFO,
  );

  AvoidUnhandledUnawaited() : super(name: 'avoid_unhandled_unawaited', description: 'Decide what happens to the error of this unawaited future.');

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (!isRuleEnabled(context, name)) {
      return;
    }
    registry.addMethodInvocation(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.methodName.name != 'unawaited' || !_isDartAsyncUnawaited(node.methodName.element)) {
      return;
    }
    final arguments = node.argumentList.arguments;
    if (arguments.length == 1 && !_handlesError(arguments.single)) {
      rule.reportAtNode(node.methodName);
    }
  }
}

bool _isDartAsyncUnawaited(Element? element) =>
    element is TopLevelFunctionElement && element.name == 'unawaited' && element.library.uri.toString() == 'dart:async';

/// Whether the future [future] passed to `unawaited` takes its error: a call of `catchError` or `onError`, or of `then` with
/// an `onError:` argument.
bool _handlesError(Argument argument) {
  final future = argument is Expression ? argument.unParenthesized : argument;
  if (future is! MethodInvocation) {
    return false;
  }
  final method = future.methodName.name;
  if (method == 'catchError' || method == 'onError') {
    return true;
  }
  return method == 'then' && future.argumentList.arguments.any((argument) => argument is NamedArgument && argument.name.lexeme == 'onError');
}
