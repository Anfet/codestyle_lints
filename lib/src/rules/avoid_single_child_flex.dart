import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';

import '../declarations.dart';
import '../flex.dart';
import '../generated_code.dart';
import '../settings.dart';

/// A `Row` or `Column` with a single child is a wrapper that can be dropped.
///
/// The rule reports the class name when `children` is a list of exactly one widget. A child that needs a flex parent
/// (`Expanded`, `Flexible`, `Spacer`) and a list with a spread, `if` or `for` are not reported.
///
/// The rule is opt-in: it runs only when the project lists it under `codestyle_lints: enable:` in its `analysis_options.yaml`.
class AvoidSingleChildFlex extends AnalysisRule {
  static const LintCode code = LintCode(
    'avoid_single_child_flex',
    "Don't wrap a single child in a '{0}'.",
    correctionMessage: "Try keeping only the child, with 'Align', 'Center' or 'Padding' if its placement matters.",
    severity: DiagnosticSeverity.INFO,
  );

  AvoidSingleChildFlex() : super(name: 'avoid_single_child_flex', description: 'Drop a Row or Column with a single child.');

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
    final flex = flexName(node);
    final elements = flex == null ? null : flexChildren(node)?.elements;
    if (flex == null || elements == null || elements.length != 1) {
      return;
    }
    final child = elements.first;
    if (child is! Expression || _needsFlexParent(child.staticType) || isGeneratedCode(context, node)) {
      return;
    }
    rule.reportAtNode(node.constructorName.type, arguments: [flex]);
  }
}

bool _needsFlexParent(DartType? type) =>
    type is InterfaceType && (isSubtypeOf(type.element, 'flutter', 'Flexible') || isType(type, 'flutter', 'Spacer'));
