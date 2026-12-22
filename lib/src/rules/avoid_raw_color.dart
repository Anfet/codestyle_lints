import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';

import '../generated_code.dart';
import '../settings.dart';

/// UI code takes its colors from the UI kit of the app, not from Flutter's palette or from a number.
///
/// The rule is opt-in: it runs only when the project lists it under `codestyle_lints: enable:` in its
/// `analysis_options.yaml`.
///
/// The advice sits on a static member of `Colors` of `package:flutter` or `package:material_ui` (the Material library
/// published apart from Flutter) other than `transparent`, and on a creation of `Color`, `Color.fromARGB` or
/// `Color.fromRGBO` of `dart:ui` whose arguments are all number literals. A color computed from a value,
/// `CupertinoColors` and generated code are not reported. A theme file is excluded with
/// `// ignore_for_file: codestyle_lints/avoid_raw_color`.
class AvoidRawColor extends AnalysisRule {
  static const LintCode code = LintCode(
    'avoid_raw_color',
    "Don't use a raw color in UI code.",
    correctionMessage: 'Try a color of the UI kit (context.kit); in a theme file, ignore the rule for the file.',
    severity: DiagnosticSeverity.INFO,
  );

  AvoidRawColor() : super(name: 'avoid_raw_color', description: "Don't use a raw color in UI code.");

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (!isRuleEnabled(context, name)) {
      return;
    }
    final visitor = _Visitor(this, context);
    registry
      ..addSimpleIdentifier(this, visitor)
      ..addInstanceCreationExpression(this, visitor)
      ..addDotShorthandConstructorInvocation(this, visitor);
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.context);

  final AnalysisRule rule;
  final RuleContext context;

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (node.name == 'transparent' || !_isStaticMemberOfColors(node.element) || node.thisOrAncestorOfType<CommentReference>() != null) {
      return;
    }
    final parent = node.parent;
    final access = switch (parent) {
      PrefixedIdentifier() when parent.identifier == node => parent,
      PropertyAccess() when parent.propertyName == node => parent,
      _ => node,
    };
    _report(access);
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    _checkCreation(node, node.constructorName.element, node.argumentList);
  }

  @override
  void visitDotShorthandConstructorInvocation(DotShorthandConstructorInvocation node) {
    _checkCreation(node, node.constructorName.element, node.argumentList);
  }

  void _checkCreation(AstNode node, Element? constructor, ArgumentList arguments) {
    if (constructor is! ConstructorElement || !const {'new', 'fromARGB', 'fromRGBO'}.contains(constructor.name)) {
      return;
    }
    final type = constructor.enclosingElement;
    if (type.name != 'Color' || type.library.uri.toString() != 'dart:ui') {
      return;
    }
    if (arguments.arguments.every((argument) => argument is IntegerLiteral || argument is DoubleLiteral)) {
      _report(node);
    }
  }

  void _report(AstNode node) {
    if (!isGeneratedCode(context, node)) {
      rule.reportAtOffset(node.offset, node.length);
    }
  }
}

/// The packages whose class `Colors` is the Material palette.
const _materialPackages = {'flutter', 'material_ui'};

/// Whether [element] is a static member of the class `Colors` of the Material library.
bool _isStaticMemberOfColors(Element? element) {
  if (element is! PropertyAccessorElement || !element.isStatic) {
    return false;
  }
  final owner = element.enclosingElement;
  final uri = element.library.uri;
  return owner is InterfaceElement && owner.name == 'Colors' && uri.scheme == 'package' && _materialPackages.contains(uri.pathSegments.first);
}
