import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../generated_code.dart';
import '../settings.dart';
import '../ui_handles.dart';

/// A literal widget key names one widget of the file: a UI check that finds two widgets by one key fails.
///
/// The advice sits on the string literal of the second and each following `Key` or `ValueKey` of Flutter or
/// `material_ui` with the same plain literal in one file. Interpolated strings, keys from constants and generated code
/// are not compared.
///
/// The rule is opt-in: it runs only when the project lists it under `codestyle_lints: enable:` in its `analysis_options.yaml`.
class DuplicateWidgetKey extends AnalysisRule {
  static const LintCode code = LintCode(
    'duplicate_widget_key',
    "The widget key '{0}' is already used in this file.",
    correctionMessage: 'Try a key that names this widget only.',
    severity: DiagnosticSeverity.INFO,
  );

  DuplicateWidgetKey() : super(name: 'duplicate_widget_key', description: 'A literal widget key is used once in a file.');

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (!isRuleEnabled(context, name)) {
      return;
    }
    registry.addCompilationUnit(this, _Visitor(this, context));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.context);

  final AnalysisRule rule;
  final RuleContext context;

  @override
  void visitCompilationUnit(CompilationUnit node) {
    if (isGeneratedCode(context, node)) {
      return;
    }
    final collector = _KeyCollector();
    node.accept(collector);
    final seen = <String>{};
    for (final literal in collector.literals) {
      if (!seen.add(literal.value)) {
        rule.reportAtNode(literal, arguments: [literal.value]);
      }
    }
  }
}

/// The plain string literals of the `Key` and `ValueKey` creations of a unit, in source order.
class _KeyCollector extends RecursiveAstVisitor<void> {
  final literals = <SimpleStringLiteral>[];

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (isWidgetKey(node)) {
      if (keyValue(node) case final SimpleStringLiteral value) {
        literals.add(value);
      }
    }
    super.visitInstanceCreationExpression(node);
  }
}
