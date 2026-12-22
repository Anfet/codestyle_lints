import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analysis_server_plugin/edit/dart/dart_fix_kind_priority.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/source/source_range.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_plugin/utilities/fixes/fixes.dart';

import '../path_patterns.dart';

/// Replaces the relative URI reported by `avoid_parent_relative_import` with its `package:` form.
///
/// The package name and the folder of the package come from the analyzed file's `pubspec.yaml`, the same way the rule
/// reads them. A target outside `lib/` has no `package:` form, so no correction is offered for it.
class UsePackageImport extends ResolvedCorrectionProducer {
  static const _kind = FixKind('codestyle_lints.fix.usePackageImport', DartFixKindPriority.standard, "Import with 'package:'");

  UsePackageImport({required super.context});

  @override
  CorrectionApplicability get applicability => CorrectionApplicability.singleLocation;

  @override
  FixKind get fixKind => _kind;

  @override
  Future<void> compute(ChangeBuilder builder) async {
    final literal = node.thisOrAncestorOfType<StringLiteral>();
    final uri = literal?.stringValue;
    if (literal == null || uri == null) {
      return;
    }
    final root = packageRootOf(unitResult.file.parent);
    final source = root == null ? null : relativePath(root.path, unitResult.file.path);
    if (root == null || source == null) {
      return;
    }
    final target = packageImportOf(source, uri, readPackageName(root));
    if (target == null) {
      return;
    }
    await builder.addDartFileEdit(file, (builder) {
      builder.addSimpleReplacement(SourceRange(literal.offset, literal.length), "'$target'");
    });
  }
}
