import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';

import '../settings.dart';

/// A local variable must not keep `context.kit`; each use reads `context.kit`.
///
/// `kit` is a getter of an extension on `BuildContext` (the UI kit of the
/// app). The rule reports the declaration of a local variable whose
/// initializer is exactly that getter. Members read through it
/// (`context.kit.textSecondary`), getters of other types named `kit`, fields
/// and arguments are not reported.
class AvoidContextKitAlias extends AnalysisRule {
  static const LintCode code = LintCode(
    'avoid_context_kit_alias',
    "Don't store 'context.kit' in a local variable.",
    correctionMessage: "Try reading 'context.kit' directly at each use.",
    severity: DiagnosticSeverity.WARNING,
  );

  AvoidContextKitAlias() : super(name: 'avoid_context_kit_alias', description: "Don't store 'context.kit' in a local variable.");

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (isRuleDisabled(context, name)) {
      return;
    }
    registry.addVariableDeclaration(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitVariableDeclaration(VariableDeclaration node) {
    final initializer = node.initializer;
    if (node.parent?.parent is! VariableDeclarationStatement || initializer == null) {
      return;
    }
    if (isContextKit(initializer)) {
      rule.reportAtOffset(node.name.offset, node.name.length);
    }
  }
}

/// Whether [expression] is `context.kit` where `context` is a `BuildContext`
/// and `kit` is a getter declared by an extension on `BuildContext`.
bool isContextKit(Expression expression) {
  if (expression is PrefixedIdentifier) {
    return _isBuildContext(expression.prefix) && _isBuildContextKit(expression.identifier);
  }
  if (expression is PropertyAccess) {
    final target = expression.target;
    return target != null && _isBuildContext(target) && _isBuildContextKit(expression.propertyName);
  }
  return false;
}

bool _isBuildContext(Expression target) {
  final type = target.staticType;
  return type is InterfaceType && type.element.name == 'BuildContext' && _isFromPackage(type.element, 'flutter');
}

bool _isBuildContextKit(SimpleIdentifier name) {
  final element = name.element;
  if (element is! PropertyAccessorElement || element.name != 'kit') {
    return false;
  }
  final owner = element.enclosingElement;
  if (owner is! ExtensionElement) {
    return false;
  }
  final extended = owner.extendedType;
  return extended is InterfaceType && extended.element.name == 'BuildContext' && _isFromPackage(extended.element, 'flutter');
}

bool _isFromPackage(Element element, String package) {
  final uri = element.library?.uri;
  return uri != null && uri.scheme == 'package' && uri.pathSegments.first == package;
}
