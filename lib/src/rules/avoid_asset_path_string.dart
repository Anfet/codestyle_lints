import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../generated_code.dart';
import '../path_patterns.dart';
import '../settings.dart';

/// UI code names an asset by the accessor of the generated `Assets` class (FlutterGen), not by a path string.
///
/// The rule is opt-in: it runs only when the project lists it under `codestyle_lints: enable:` in its
/// `analysis_options.yaml`, so a project without FlutterGen leaves it off.
///
/// The advice sits on a string literal of a file under `lib/` whose value starts with `assets/`; for an interpolated
/// string the text before the first interpolation counts. A plain literal that names a folder (its last segment has no
/// `.`, such as the `path:` of `EasyLocalization`) has no accessor and is not reported; neither is generated code.
class AvoidAssetPathString extends AnalysisRule {
  static const LintCode code = LintCode(
    'avoid_asset_path_string',
    "Don't reference an asset by a path string.",
    correctionMessage: 'Try the generated Assets class (FlutterGen).',
    severity: DiagnosticSeverity.INFO,
  );

  AvoidAssetPathString() : super(name: 'avoid_asset_path_string', description: "Don't reference an asset by a path string.");

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (!isRuleEnabled(context, name)) {
      return;
    }
    final visitor = _Visitor(this, context);
    registry
      ..addSimpleStringLiteral(this, visitor)
      ..addStringInterpolation(this, visitor);
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.context);

  final AnalysisRule rule;
  final RuleContext context;

  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) {
    final value = node.value;
    // A folder has no accessor in `Assets`, so the advice could not be followed.
    if (value.substring(value.lastIndexOf('/') + 1).contains('.')) {
      _check(node, value);
    }
  }

  @override
  void visitStringInterpolation(StringInterpolation node) {
    _check(node, (node.elements.first as InterpolationString).value);
  }

  void _check(StringLiteral node, String start) {
    // The URI of a directive is a Dart file, also when its folder is named `assets`.
    if (!start.startsWith('assets/') || node.parent is UriBasedDirective || node.parent is Configuration) {
      return;
    }
    final root = context.package?.root.path;
    final path = context.currentUnit?.file.path;
    if (root == null || path == null || !(relativePath(root, path)?.startsWith('lib/') ?? false)) {
      return;
    }
    if (!isGeneratedCode(context, node)) {
      rule.reportAtOffset(node.offset, node.length);
    }
  }
}
