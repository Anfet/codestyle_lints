import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../generated_code.dart';
import '../settings.dart';
import '../ui_handles.dart';

/// An interactive control carries a key, so that a UI check finds it without guessing by text.
///
/// The advice sits on the class name of a creation without `key:` of a Flutter or `material_ui` control (buttons,
/// `IconButton`, `FloatingActionButton`, text fields, `Checkbox`, `Switch`, `Radio`), of a `ListTile`, `InkWell` or
/// `GestureDetector` with `onTap` or `onLongPress`, or of a class listed under `codestyle_lints: ui_handles: widgets:`.
/// The controls inside the declaration of a listed class or of its `State`, and generated code, are not reported.
///
/// The rule is opt-in: it runs only when the project lists it under `codestyle_lints: enable:` in its `analysis_options.yaml`.
class MissingWidgetKey extends AnalysisRule {
  static const LintCode code = LintCode(
    'missing_widget_key',
    "The interactive widget '{0}' has no key.",
    correctionMessage: "Try a key such as 'ValueKey('<screen>_<element>')' so that a UI check finds the widget.",
    severity: DiagnosticSeverity.INFO,
  );

  MissingWidgetKey() : super(name: 'missing_widget_key', description: 'An interactive widget has a key.');

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (!isRuleEnabled(context, name)) {
      return;
    }
    registry.addInstanceCreationExpression(this, _Visitor(this, context, projectUiHandleWidgets(context)));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.context, this.projectWidgets);

  final AnalysisRule rule;
  final RuleContext context;
  final Set<String> projectWidgets;

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (namedArgument(node.argumentList, 'key') != null || !isInteractiveWidget(node, projectWidgets)) {
      return;
    }
    if (isInsideProjectWidget(node, projectWidgets) || isGeneratedCode(context, node)) {
      return;
    }
    final name = node.constructorName.type.name;
    rule.reportAtOffset(name.offset, name.length, arguments: [name.lexeme]);
  }
}
