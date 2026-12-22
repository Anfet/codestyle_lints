import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../path_patterns.dart';
import '../settings.dart';

/// An `import` or `export` under `lib/` whose URI goes through `..` (`import '../../domain/cart.dart';`).
///
/// The diagnostic sits on the URI string, also on the URI of a conditional import or export. The correction names the
/// `package:` form of the target when the target is under `lib/` and the package has a name in its `pubspec.yaml`; the
/// quick fix replaces the URI with it. A target outside `lib/` gets a general correction and no quick fix. `part` and
/// `part of` are not checked, and neither are files outside `lib/`. A `// ignore: codestyle_lints/avoid_parent_relative_import`
/// comment excludes a line.
class AvoidParentRelativeImport extends AnalysisRule {
  static const LintCode code = LintCode(
    'avoid_parent_relative_import',
    "Don't import a file through '..'.",
    correctionMessage: '{0}',
    severity: DiagnosticSeverity.WARNING,
  );

  AvoidParentRelativeImport() : super(name: 'avoid_parent_relative_import', description: "Don't import a file through '..' inside lib/.");

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (isRuleDisabled(context, name)) {
      return;
    }
    final root = context.package?.root;
    final unit = context.currentUnit ?? context.definingUnit;
    if (root == null) {
      return;
    }
    final source = relativePath(root.path, unit.file.path);
    if (source == null || !source.startsWith('lib/')) {
      return;
    }
    final visitor = _Visitor(this, source, readPackageName(root));
    registry.addImportDirective(this, visitor);
    registry.addExportDirective(this, visitor);
  }
}

const _withoutPackageImport = "Import a file under lib/ through its 'package:' path.";

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.source, this.ownPackage);

  final AnalysisRule rule;

  /// The analyzed file, as a path from the package root.
  final String source;

  /// The name of the analyzed package, or `null` when its `pubspec.yaml` has none.
  final String? ownPackage;

  @override
  void visitImportDirective(ImportDirective node) => _checkNamespace(node);

  @override
  void visitExportDirective(ExportDirective node) => _checkNamespace(node);

  void _checkNamespace(NamespaceDirective node) {
    _checkUri(node.uri);
    for (final configuration in node.configurations) {
      _checkUri(configuration.uri);
    }
  }

  void _checkUri(StringLiteral literal) {
    final uri = literal.stringValue;
    if (uri == null) {
      return;
    }
    // The raw segments: `Uri` would drop `ui/..` from `ui/../domain/cart.dart`.
    final parsed = Uri.tryParse(uri);
    if (parsed == null || parsed.hasScheme || !uri.split('/').contains('..')) {
      return;
    }
    rule.reportAtNode(literal, arguments: [_correction(source, uri, ownPackage)]);
  }
}

/// The correction for the import [uri] of [source]: the `package:` form when the target has one, a general hint otherwise.
String _correction(String source, String uri, String? packageName) {
  final target = packageImportOf(source, uri, packageName);
  return target == null ? _withoutPackageImport : "Try '$target'.";
}
