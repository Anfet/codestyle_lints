import 'package:analyzer_testing/utilities/utilities.dart' show analysisOptionsContent;
import 'package:codestyle_lints/src/fixes/use_edge_insets_shorthand.dart';
import 'package:codestyle_lints/src/rules/prefer_edge_insets_symmetric_or_only.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(PreferEdgeInsetsSymmetricOrOnlyTest);
  });
}

const _header = '''
import 'package:flutter/material.dart';
''';

const _screenSizes = '''
extension on int {
  double get w => toDouble();
  double get h => toDouble();
}
''';

@reflectiveTest
class PreferEdgeInsetsSymmetricOrOnlyTest extends CodestyleRuleTest {
  @override
  bool get addFlutterPackageDep => true;

  @override
  void setUp() {
    rule = PreferEdgeInsetsSymmetricOrOnly();
    super.setUp();
    newFile(analysisOptionsPath, analysisOptionsContent(rules: [rule.name]) + 'codestyle_lints:\n  enable: [${rule.name}]\n');
  }

  /// Asserts that the creation [expression] is reported at its constructor name and that the quick fix replaces it with
  /// [replacement].
  Future<void> _assertRow(String expression, String replacement, {String prelude = ''}) async {
    final code = '$_header$prelude\nfinal insets = $expression;\n';
    await assertFix(
      code,
      lint(code.indexOf('fromLTRB'), 'fromLTRB'.length, correctionContains: "Try '$replacement'."),
      (context) => UseEdgeInsetsShorthand(context: context),
      code.replaceFirst(expression, replacement),
    );
  }

  Future<void> test_four_sides_with_symmetric_pairs_become_symmetric() => _assertRow(
    'EdgeInsets.fromLTRB(16, 8, 16, 8)',
    'EdgeInsets.symmetric(horizontal: 16, vertical: 8)',
  );

  Future<void> test_const_keyword_is_kept_and_zero_pair_is_left_out() => _assertRow(
    'const EdgeInsets.fromLTRB(16, 0, 16, 0)',
    'const EdgeInsets.symmetric(horizontal: 16)',
  );

  Future<void> test_four_equal_sides_become_all() => _assertRow('EdgeInsets.fromLTRB(8, 8, 8, 8)', 'EdgeInsets.all(8)');

  Future<void> test_four_zero_sides_become_zero() => _assertRow('EdgeInsets.fromLTRB(0, 0, 0, 0)', 'EdgeInsets.zero');

  Future<void> test_const_keyword_is_dropped_before_the_static_zero() => _assertRow('const EdgeInsets.fromLTRB(0, 0, 0, 0)', 'EdgeInsets.zero');

  Future<void> test_unequal_sides_become_only_without_zero_sides() =>
      _assertRow('EdgeInsets.fromLTRB(16, 8, 0, 0)', 'EdgeInsets.only(left: 16, top: 8)');

  Future<void> test_sides_with_different_suffixes_become_only_with_all_sides() => _assertRow(
    'EdgeInsets.fromLTRB(16.w, 8, 16.h, 8)',
    'EdgeInsets.only(left: 16.w, top: 8, right: 16.h, bottom: 8)',
    prelude: _screenSizes,
  );

  Future<void> test_integer_and_double_literal_of_the_same_value_are_equal() => _assertRow(
    'EdgeInsets.fromLTRB(16, 8, 16.0, 8)',
    'EdgeInsets.symmetric(horizontal: 16, vertical: 8)',
  );

  Future<void> test_directional_constructor_is_not_reported() async {
    await assertNoDiagnostics('''${_header}final insets = EdgeInsetsDirectional.fromSTEB(16, 8, 16, 8);
''');
  }

  Future<void> test_view_padding_constructor_is_not_reported() async {
    await assertNoDiagnostics('''${_header}final insets = EdgeInsets.fromViewPadding(16, 8, 16, 8);
''');
  }

  Future<void> test_without_enable_key_is_not_reported() async {
    newFile(analysisOptionsPath, analysisOptionsContent(rules: [rule.name]));
    await assertNoDiagnostics('''${_header}final insets = EdgeInsets.fromLTRB(16, 8, 16, 8);
''');
  }

  Future<void> test_generated_file_is_not_reported() async {
    final path = '$testPackageLibPath/insets.g.dart';
    newFile(path, '''${_header}final insets = EdgeInsets.fromLTRB(16, 8, 16, 8);
''');
    await assertNoDiagnosticsInFile(path);
  }

  Future<void> test_file_with_generated_header_is_not_reported() async {
    await assertNoDiagnostics('''// GENERATED CODE - DO NOT MODIFY BY HAND
${_header}final insets = EdgeInsets.fromLTRB(16, 8, 16, 8);
''');
  }
}
