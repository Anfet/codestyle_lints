import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../generated_code.dart';
import '../settings.dart';

/// A library is imported once: not without a prefix and once more with one.
///
/// The rule reports the prefix of the second import. Both imports are compared by the library they resolve to, so a
/// relative and a `package:` URI of one file count as the same. A `deferred` import and two prefixed imports are not
/// reported.
///
/// The rule is opt-in: it runs only when the project lists it under `codestyle_lints: enable:` in its `analysis_options.yaml`.
class DuplicatePrefixedImport extends AnalysisRule {
  static const LintCode code = LintCode(
    'duplicate_prefixed_import',
    "Don't import a library again with the prefix '{0}'.",
    correctionMessage: "Try removing this import, and resolving a name clash by renaming your own symbol or with 'hide' or 'show'.",
    severity: DiagnosticSeverity.INFO,
  );

  DuplicatePrefixedImport() : super(name: 'duplicate_prefixed_import', description: 'Import a library once.');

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
    final imports = node.directives.whereType<ImportDirective>().toList();
    final plain = {
      for (final import in imports)
        if (import.prefix == null) ?import.libraryImport?.importedLibrary,
    };
    for (final import in imports) {
      final prefix = import.prefix;
      if (prefix != null &&
          import.deferredKeyword == null &&
          plain.contains(import.libraryImport?.importedLibrary) &&
          !isGeneratedCode(context, node)) {
        rule.reportAtNode(prefix, arguments: [prefix.name]);
      }
    }
  }
}
