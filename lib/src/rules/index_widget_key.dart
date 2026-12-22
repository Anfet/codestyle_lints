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

/// A list item key is built from the item, not from its index: the index moves when the list changes.
///
/// The advice sits on a `Key`, `ValueKey` or `ObjectKey` of Flutter or `material_ui` whose value uses the `index`, the
/// second parameter of an `itemBuilder` or `separatorBuilder` of `ListView`, `GridView` or `PageView`, or of the builder of
/// `SliverChildBuilderDelegate`. An index that only selects the item (`items[i].id`) is not a use, and generated code is
/// not reported.
///
/// The rule is opt-in: it runs only when the project lists it under `codestyle_lints: enable:` in its `analysis_options.yaml`.
class IndexWidgetKey extends AnalysisRule {
  static const LintCode code = LintCode(
    'index_widget_key',
    "Don't build a widget key from the list index.",
    correctionMessage: r"Try a key built from the item id, such as 'ValueKey('plan_tile_${plan.id}')'.",
    severity: DiagnosticSeverity.INFO,
  );

  IndexWidgetKey() : super(name: 'index_widget_key', description: "Don't build a widget key from the list index.");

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
    if (!isWidgetKeyOrObjectKey(node)) {
      return;
    }
    final indexes = enclosingItemIndexes(node);
    if (indexes.isEmpty) {
      return;
    }
    final finder = _IndexUseFinder(indexes);
    node.argumentList.accept(finder);
    if (finder.found && !isGeneratedCode(context, node)) {
      rule.reportAtNode(node);
    }
  }
}

/// Finds a read of one of [indexes] that is not the index of an `items[i]` lookup.
class _IndexUseFinder extends RecursiveAstVisitor<void> {
  _IndexUseFinder(this.indexes);

  final Set<Element> indexes;
  bool found = false;

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    final parent = node.parent;
    if (indexes.contains(node.element) && !(parent is IndexExpression && parent.index == node)) {
      found = true;
    }
  }
}
