import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';
import 'package:analyzer/file_system/file_system.dart';
import 'package:yaml/yaml.dart';

import '../path_patterns.dart';
import '../settings.dart';

/// An `import` that the project's `codestyle_lints: import_boundaries:` map forbids.
///
/// The map belongs to the project: without it the rule reports nothing. The source is the path of the analyzed file
/// from the package root (`lib/ui/billing/bloc/billing_bloc.dart`). The target is the URI of the directive reduced to
/// one form: `package:` of the own package and a relative path both become `lib/...`, another package and `dart:` stay
/// as written. The first entry whose `from` matches the source (and `except` does not) and whose `deny` matches the
/// target (and `allow` does not) is reported on the URI string, once per directive. `export`, `part`, the URIs of
/// conditional imports and what a library re-exports are not checked.
class ImportBoundaries extends AnalysisRule {
  static const LintCode code = LintCode(
    'import_boundaries',
    "Don't import '{0}' here (import boundary '{1}').",
    correctionMessage: '{2}',
    severity: DiagnosticSeverity.WARNING,
  );

  ImportBoundaries() : super(name: 'import_boundaries', description: "Don't import across the import boundaries of the project.");

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (isRuleDisabled(context, name)) {
      return;
    }
    final boundaries = projectImportBoundaries(context);
    if (boundaries.isEmpty) {
      return;
    }
    final root = context.package?.root;
    final unit = context.currentUnit ?? context.definingUnit;
    if (root == null) {
      return;
    }
    final source = relativePath(root.path, unit.file.path);
    if (source == null) {
      return;
    }
    final applicable = [
      for (final boundary in boundaries)
        if (matchesAnyPattern(boundary.from, source) && !matchesAnyPattern(boundary.except, source)) boundary,
    ];
    if (applicable.isEmpty) {
      return;
    }
    registry.addImportDirective(this, _Visitor(this, applicable, source, _packageName(root)));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.boundaries, this.source, this.ownPackage);

  final AnalysisRule rule;

  /// The entries whose `from` matches the analyzed file, in map order.
  final List<ImportBoundary> boundaries;

  /// The analyzed file, as a path from the package root.
  final String source;

  /// The name of the analyzed package, or `null` when its `pubspec.yaml` has none.
  final String? ownPackage;

  @override
  void visitImportDirective(ImportDirective node) {
    final uri = node.uri.stringValue;
    if (uri == null) {
      return;
    }
    final target = _target(uri);
    if (target == null) {
      return;
    }
    for (final boundary in boundaries) {
      if (matchesAnyPattern(boundary.deny, target) && !matchesAnyPattern(boundary.allow, target)) {
        final hint = boundary.hint ?? "Try importing it from a layer that '${boundary.name}' allows.";
        rule.reportAtNode(node.uri, arguments: [target, boundary.name, hint]);
        return;
      }
    }
  }

  /// The import URI [uri] as `lib/...` for the own package, as written for another package or `dart:`.
  String? _target(String uri) {
    final parsed = Uri.tryParse(uri);
    if (parsed == null) {
      return null;
    }
    if (parsed.scheme == 'package') {
      final segments = parsed.pathSegments;
      if (segments.length < 2) {
        return uri;
      }
      return segments.first == ownPackage ? 'lib/${segments.skip(1).join('/')}' : uri;
    }
    if (parsed.scheme.isNotEmpty) {
      return parsed.scheme == 'dart' ? uri : null;
    }
    return _resolveRelative(parsed.pathSegments);
  }

  /// The relative [segments] resolved against the folder of the analyzed file; `null` when they leave the package.
  String? _resolveRelative(List<String> segments) {
    final resolved = source.split('/')..removeLast();
    for (final segment in segments) {
      if (segment == '..') {
        if (resolved.isEmpty) {
          return null;
        }
        resolved.removeLast();
      } else if (segment != '.' && segment.isNotEmpty) {
        resolved.add(segment);
      }
    }
    return resolved.join('/');
  }
}

/// The `name` of the `pubspec.yaml` in [root], or `null` when it is missing, unreadable or has no name.
String? _packageName(Folder root) {
  try {
    final file = root.getFile('pubspec.yaml');
    final pubspec = file.exists ? loadYaml(file.readAsStringSync()) : null;
    final name = pubspec is YamlMap ? pubspec['name'] : null;
    return name is String ? name : null;
  } catch (_) {
    return null;
  }
}
