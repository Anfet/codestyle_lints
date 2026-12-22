import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';

import '../edge_insets_shorthand.dart';
import '../generated_code.dart';
import '../settings.dart';

/// `EdgeInsets.fromLTRB` with four sides names the shorthand that the sides allow: `zero`, `all`, `symmetric` or `only`.
///
/// The advice sits on the constructor name of a creation of `EdgeInsets.fromLTRB` of `package:flutter`. The correction is
/// the shorthand from `edgeInsetsShorthand`, and the quick fix replaces the creation with it. `EdgeInsetsDirectional`,
/// `EdgeInsets.fromViewPadding` and generated code are not reported.
///
/// The rule is opt-in: it runs only when the project lists it under `codestyle_lints: enable:` in its `analysis_options.yaml`.
class PreferEdgeInsetsSymmetricOrOnly extends AnalysisRule {
  static const LintCode code = LintCode(
    'prefer_edge_insets_symmetric_or_only',
    "Prefer 'EdgeInsets.symmetric' or 'EdgeInsets.only' over 'EdgeInsets.fromLTRB'.",
    correctionMessage: "Try '{0}'.",
    severity: DiagnosticSeverity.INFO,
  );

  PreferEdgeInsetsSymmetricOrOnly()
    : super(
        name: 'prefer_edge_insets_symmetric_or_only',
        description: "Prefer 'EdgeInsets.symmetric' or 'EdgeInsets.only' over 'EdgeInsets.fromLTRB'.",
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (!isRuleEnabled(context, name)) {
      return;
    }
    registry.addInstanceCreationExpression(this, _Visitor(this, context));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.context);

  final AnalysisRule rule;
  final RuleContext context;

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    final name = node.constructorName.name;
    final constructor = node.constructorName.element;
    if (name == null || name.name != 'fromLTRB' || !_isEdgeInsetsFromLtrb(constructor)) {
      return;
    }
    final replacement = edgeInsetsShorthand(node);
    if (replacement == null || isGeneratedCode(context, node)) {
      return;
    }
    rule.reportAtNode(name, arguments: [replacement]);
  }
}

/// Whether [constructor] is `EdgeInsets.fromLTRB` of the Flutter package.
bool _isEdgeInsetsFromLtrb(Element? constructor) {
  if (constructor is! ConstructorElement || constructor.name != 'fromLTRB') {
    return false;
  }
  final uri = constructor.library.uri;
  return constructor.enclosingElement.name == 'EdgeInsets' && uri.scheme == 'package' && uri.pathSegments.first == 'flutter';
}
