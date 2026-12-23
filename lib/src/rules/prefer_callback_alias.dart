import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../callback_alias.dart';
import '../generated_code.dart';
import '../settings.dart';

/// A callback without parameters is named by Flutter's alias.
///
/// The rule reports `void Function()` and `Future<void> Function()`, also nullable, in a library that imports Flutter. A
/// `typedef` names a type of its own and is not reported.
///
/// The rule is opt-in: it runs only when the project lists it under `codestyle_lints: enable:` in its `analysis_options.yaml`.
class PreferCallbackAlias extends AnalysisRule {
  static const LintCode code = LintCode(
    'prefer_callback_alias',
    "Use '{0}' instead of spelling the function type out.",
    correctionMessage: "Try '{0}'.",
    severity: DiagnosticSeverity.INFO,
  );

  PreferCallbackAlias() : super(name: 'prefer_callback_alias', description: 'Use the callback aliases of Flutter.');

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (!isRuleEnabled(context, name) || !_importsFlutter(context)) {
      return;
    }
    registry.addGenericFunctionType(this, _Visitor(this, context));
  }
}

bool _importsFlutter(RuleContext context) =>
    context.libraryElement?.firstFragment.libraryImports.any((import) {
      final uri = import.importedLibrary?.uri;
      return uri != null && uri.scheme == 'package' && uri.pathSegments.first == 'flutter';
    }) ??
    false;

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.context);

  final AnalysisRule rule;
  final RuleContext context;

  @override
  void visitGenericFunctionType(GenericFunctionType node) {
    final alias = callbackAlias(node);
    if (alias == null || node.parent is GenericTypeAlias || isGeneratedCode(context, node)) {
      return;
    }
    rule.reportAtNode(node, arguments: [alias]);
  }
}
