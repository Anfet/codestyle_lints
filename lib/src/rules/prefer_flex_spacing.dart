import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../flex.dart';
import '../generated_code.dart';
import '../settings.dart';

/// Equal gaps between the children of a `Row` or `Column` are its `spacing`.
///
/// The rule reports the class name when `children` is a list of widgets with one and the same gap between all neighbours
/// (see [uniformGap]).
///
/// The rule is opt-in: it runs only when the project lists it under `codestyle_lints: enable:` in its `analysis_options.yaml`.
class PreferFlexSpacing extends AnalysisRule {
  static const LintCode code = LintCode(
    'prefer_flex_spacing',
    "Use 'spacing' instead of equal gaps between the children.",
    correctionMessage: "Try 'spacing: {0}' and removing the gap widgets.",
    severity: DiagnosticSeverity.INFO,
  );

  PreferFlexSpacing() : super(name: 'prefer_flex_spacing', description: "Use 'spacing' for equal gaps.");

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
    final size = uniformGap(node);
    if (size == null || isGeneratedCode(context, node)) {
      return;
    }
    rule.reportAtNode(node.constructorName.type, arguments: [size.toSource()]);
  }
}
