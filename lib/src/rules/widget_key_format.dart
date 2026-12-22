import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../generated_code.dart';
import '../settings.dart';
import '../ui_handles.dart';

/// A literal widget key is named `<screen>_<element>` in `snake_case`.
///
/// The advice sits on the string literal of a `Key` or `ValueKey` of Flutter or `material_ui` whose value is not
/// `snake_case` of two or more words (`plans_buy`). In an interpolated string the text before the first interpolation is
/// checked: it is `snake_case` and ends with `_` (`'plan_tile_${plan.id}'`). A string that starts with an interpolation,
/// a key from a constant or another expression, and generated code are not reported. The screen in the name is not
/// compared with the file.
///
/// The rule is opt-in: it runs only when the project lists it under `codestyle_lints: enable:` in its `analysis_options.yaml`.
class WidgetKeyFormat extends AnalysisRule {
  static const LintCode code = LintCode(
    'widget_key_format',
    "The widget key isn't named '<screen>_<element>' in snake_case.",
    correctionMessage: "Try a name such as 'plans_buy_button', or a prefix such as 'plan_tile_' before an interpolation.",
    severity: DiagnosticSeverity.INFO,
  );

  WidgetKeyFormat() : super(name: 'widget_key_format', description: "A widget key is named '<screen>_<element>' in snake_case.");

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

/// `snake_case` of two or more words.
final _name = RegExp(r'^[a-z0-9]+(_[a-z0-9]+)+$');

/// `snake_case` words that end with `_`, the static part before an interpolation.
final _prefix = RegExp(r'^[a-z0-9]+(_[a-z0-9]+)*_$');

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.context);

  final AnalysisRule rule;
  final RuleContext context;

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (!isWidgetKey(node)) {
      return;
    }
    final value = keyValue(node);
    final valid = switch (value) {
      SimpleStringLiteral() => _name.hasMatch(value.value),
      StringInterpolation() => _validPrefix((value.elements.first as InterpolationString).value),
      _ => true,
    };
    if (!valid && !isGeneratedCode(context, node)) {
      rule.reportAtNode(value);
    }
  }

  /// An empty prefix (the string starts with an interpolation) has nothing to check.
  bool _validPrefix(String prefix) => prefix.isEmpty || _prefix.hasMatch(prefix);
}
