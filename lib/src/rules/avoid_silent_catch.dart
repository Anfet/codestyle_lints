import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../settings.dart';

/// An empty `catch` must not swallow the error silently: log it or explain why it is ignored.
///
/// The rule reports the `catch` keyword of a catch clause whose exception parameter is named only with underscores
/// (`_`, `__`) and whose block has no statements and no comment inside the braces. `empty_catches` of `flutter_lints`
/// covers an empty `catch (e) {}`; this rule covers the underscore name, which that rule accepts as a sign of intent.
/// A comment inside the braces, a statement in the block and a stack trace parameter do not change the result. A
/// comment above `catch` or after `}` does not count.
class AvoidSilentCatch extends AnalysisRule {
  static const LintCode code = LintCode(
    'avoid_silent_catch',
    "Don't swallow an error in an empty catch.",
    correctionMessage: 'Try logging it with warn(...), or explain why inside the block.',
    severity: DiagnosticSeverity.WARNING,
  );

  AvoidSilentCatch() : super(name: 'avoid_silent_catch', description: "Don't swallow an error in an empty catch.");

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (isRuleDisabled(context, name)) {
      return;
    }
    registry.addCatchClause(this, _Visitor(this));
  }
}

final _underscoreName = RegExp(r'^_+$');

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitCatchClause(CatchClause node) {
    final parameter = node.exceptionParameter;
    if (parameter == null || !_underscoreName.hasMatch(parameter.name.lexeme)) {
      return;
    }
    final body = node.body;
    if (body.statements.isNotEmpty || body.rightBracket.precedingComments != null) {
      return;
    }
    final keyword = node.catchKeyword;
    if (keyword == null) {
      return;
    }
    rule.reportAtOffset(keyword.offset, keyword.length);
  }
}
