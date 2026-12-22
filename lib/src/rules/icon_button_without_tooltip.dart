import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';

import '../generated_code.dart';
import '../settings.dart';
import '../ui_handles.dart';

/// An `IconButton` carries a `tooltip`: it labels the icon for accessibility, and a UI check finds the button by it.
///
/// The advice sits on the class name of a creation of `IconButton` of Flutter or `material_ui`, by any constructor,
/// without `tooltip:`. A button that is the `child` of a `Tooltip`, or of a `Semantics` with a `label`, is labeled by that
/// parent and is not reported. Other icon-only controls are not checked, and neither is generated code.
///
/// The rule is opt-in: it runs only when the project lists it under `codestyle_lints: enable:` in its `analysis_options.yaml`.
class IconButtonWithoutTooltip extends AnalysisRule {
  static const LintCode code = LintCode(
    'icon_button_without_tooltip',
    "The 'IconButton' has no tooltip.",
    correctionMessage: "Try a 'tooltip' that names the action; it labels the button for accessibility and UI checks.",
    severity: DiagnosticSeverity.INFO,
  );

  IconButtonWithoutTooltip() : super(name: 'icon_button_without_tooltip', description: "An 'IconButton' has a tooltip.");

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
    final constructor = node.constructorName.element;
    if (constructor is! ConstructorElement || constructor.enclosingElement.name != 'IconButton') {
      return;
    }
    // Without project widgets only Flutter's IconButton passes, not a project class of the same name.
    if (!isInteractiveWidget(node, const {}) || namedArgument(node.argumentList, 'tooltip') != null || isGeneratedCode(context, node)) {
      return;
    }
    if (isLabeledByParent(node)) {
      return;
    }
    final name = node.constructorName.type.name;
    rule.reportAtOffset(name.offset, name.length);
  }
}
