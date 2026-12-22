import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';

import '../settings.dart';

/// `String.fromEnvironment`, `int.fromEnvironment`, `bool.fromEnvironment` and `bool.hasEnvironment` read a value
/// given with `--dart-define`, and the analyzer accepts them only in a constant context. Without `const` the call
/// is not guaranteed to read the define at compile time.
///
/// The rule reports a call of one of these constructors of `dart:core` that is not `const` and not in a constant
/// context, on the constructor name, and names the constructor in the message. A call whose arguments are all
/// constants gets the correction that puts `const` before the call; a call with an argument that is not
/// a constant keeps the warning without a correction. `const` calls, a call in a `const` variable or field, in a
/// `const` collection, as an argument of a `const` constructor, as a default value or in an annotation are not
/// reported.
class ConstFromEnvironment extends AnalysisRule {
  static const LintCode code = LintCode(
    'const_from_environment',
    "'{0}' works only in a constant context.",
    correctionMessage: "Try adding 'const'.",
    severity: DiagnosticSeverity.WARNING,
  );

  ConstFromEnvironment()
    : super(name: 'const_from_environment', description: "Use 'const' with 'fromEnvironment' and 'hasEnvironment' of dart:core.");

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (isRuleDisabled(context, name)) {
      return;
    }
    final visitor = _Visitor(this);
    registry.addInstanceCreationExpression(this, visitor);
    registry.addDotShorthandConstructorInvocation(this, visitor);
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (node.isConst) {
      return;
    }
    _check(node, node.constructorName.element, node.constructorName.name);
  }

  @override
  void visitDotShorthandConstructorInvocation(DotShorthandConstructorInvocation node) {
    if (node.isConst) {
      return;
    }
    _check(node, node.constructorName.element, node.constructorName);
  }

  void _check(Expression call, Element? constructor, SimpleIdentifier? name) {
    if (constructor is! ConstructorElement || name == null || call.inConstantContext || !_isEnvironmentConstructor(constructor)) {
      return;
    }
    rule.reportAtNode(name, arguments: ['${constructor.enclosingElement.name}.${constructor.name}']);
  }
}

/// Whether [constructor] is `fromEnvironment` of `String`, `int` or `bool`, or `hasEnvironment` of `bool`, all in `dart:core`.
bool _isEnvironmentConstructor(ConstructorElement constructor) {
  final owner = constructor.enclosingElement;
  if (owner.library.uri.toString() != 'dart:core') {
    return false;
  }
  return switch (constructor.name) {
    'fromEnvironment' => const {'String', 'int', 'bool'}.contains(owner.name),
    'hasEnvironment' => owner.name == 'bool',
    _ => false,
  };
}
