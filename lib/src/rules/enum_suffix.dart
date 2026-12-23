import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../generated_code.dart';
import '../settings.dart';

/// The name of an enum ends with `Enum`.
///
/// The rule is opt-in: it runs only when the project lists it under `codestyle_lints: enable:` in its `analysis_options.yaml`.
class EnumSuffix extends AnalysisRule {
  static const LintCode code = LintCode(
    'enum_suffix',
    "The enum '{0}' should end with 'Enum'.",
    correctionMessage: "Try renaming it to '{0}Enum'.",
    severity: DiagnosticSeverity.INFO,
  );

  EnumSuffix() : super(name: 'enum_suffix', description: "End an enum name with 'Enum'.");

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (!isRuleEnabled(context, name)) {
      return;
    }
    registry.addEnumDeclaration(this, _Visitor(this, context));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.context);

  final AnalysisRule rule;
  final RuleContext context;

  @override
  void visitEnumDeclaration(EnumDeclaration node) {
    final name = node.namePart.typeName;
    if (name.lexeme.endsWith('Enum') || isGeneratedCode(context, node)) {
      return;
    }
    rule.reportAtOffset(name.offset, name.length, arguments: [name.lexeme]);
  }
}
