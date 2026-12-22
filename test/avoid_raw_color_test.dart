import 'package:analyzer/src/ignore_comments/ignore_info.dart'; // ignore: implementation_imports
import 'package:analyzer_testing/utilities/utilities.dart' show analysisOptionsContent;
import 'package:codestyle_lints/src/rules/avoid_raw_color.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidRawColorTest);
  });
}

const _header = '''
import 'package:flutter/material.dart';
''';

@reflectiveTest
class AvoidRawColorTest extends CodestyleRuleTest {
  @override
  bool get addFlutterPackageDep => true;

  @override
  void setUp() {
    rule = AvoidRawColor();
    newPackage('material_ui').addFile('lib/material_ui.dart', r'''
import 'dart:ui';

export 'dart:ui' show Color;

abstract final class Colors {
  static const Color white = Color(0xFFFFFFFF);
}
''');
    super.setUp();
    _writeOptions('codestyle_lints:\n  enable: [avoid_raw_color]\n');
  }

  /// Replaces the options of the test package: the plugin rule stays registered and [settings] is the project's own part.
  void _writeOptions(String settings) {
    newFile(analysisOptionsPath, analysisOptionsContent(rules: [rule.name]) + settings);
  }

  /// Asserts that [code] reports exactly the [expressions], each found at its first occurrence.
  Future<void> _assertReported(String code, List<String> expressions) => assertDiagnostics(code, [
    for (final expression in expressions) lint(code.indexOf(expression), expression.length),
  ]);

  /// Asserts that the advice for [code] is found and then dropped by the `ignore` comments, the way the analysis server
  /// filters the diagnostics of a plugin.
  Future<void> _assertIgnored(String code) async {
    newFile(testFile.path, code);
    final unit = await resolveFile(testFile.path);
    final ignores = IgnoreInfo.forDart(unit.unit, unit.content);
    final reported = [
      for (final diagnostic in unit.diagnostics)
        if (diagnostic.diagnosticCode == AvoidRawColor.code) diagnostic,
    ];
    assertDiagnosticsIn(reported, [lint(unit.content.indexOf('Colors.grey'), 'Colors.grey'.length)]);
    assertDiagnosticsIn([
      for (final diagnostic in reported)
        if (!ignores.ignored(diagnostic, pluginName: 'codestyle_lints')) diagnostic,
    ], []);
  }

  Future<void> test_colors_member_is_reported() async {
    await _assertReported(
      '''${_header}
Color f() => Colors.grey;
''',
      ['Colors.grey'],
    );
  }

  Future<void> test_shade_of_colors_member_is_reported_on_the_member() async {
    await _assertReported(
      '''${_header}
Color f() => Colors.red.shade100;
''',
      ['Colors.red'],
    );
  }

  Future<void> test_method_on_colors_member_is_reported_on_the_member() async {
    await _assertReported(
      '''${_header}
Color f() => Colors.black.withValues(alpha: .5);
''',
      ['Colors.black'],
    );
  }

  Future<void> test_colors_member_through_import_prefix_is_reported() async {
    await _assertReported(
      '''
import 'package:flutter/material.dart' as material;

material.Color f() => material.Colors.grey;
''',
      ['material.Colors.grey'],
    );
  }

  Future<void> test_colors_member_of_material_ui_is_reported() async {
    await _assertReported(
      '''
import 'package:material_ui/material_ui.dart';

Color f() => Colors.white;
''',
      ['Colors.white'],
    );
  }

  Future<void> test_color_with_literal_is_reported() async {
    await _assertReported(
      '''${_header}
const color = const Color(0xFF1E1E1E);
''',
      ['const Color(0xFF1E1E1E)'],
    );
  }

  Future<void> test_color_without_const_keyword_is_reported() async {
    await _assertReported(
      '''${_header}
Color f() => Color(0xFF1E1E1E);
''',
      ['Color(0xFF1E1E1E)'],
    );
  }

  Future<void> test_from_argb_and_from_rgbo_with_literals_are_reported() async {
    await _assertReported(
      '''${_header}
Color f() => Color.fromARGB(255, 0, 0, 0);
Color g() => Color.fromRGBO(0, 0, 0, 0.5);
''',
      ['Color.fromARGB(255, 0, 0, 0)', 'Color.fromRGBO(0, 0, 0, 0.5)'],
    );
  }

  Future<void> test_dot_shorthand_creation_is_reported() async {
    await _assertReported(
      '''${_header}
const Color color = .fromARGB(255, 0, 0, 0);
''',
      ['.fromARGB(255, 0, 0, 0)'],
    );
  }

  Future<void> test_transparent_is_not_reported() async {
    await assertNoDiagnostics('''${_header}
Color f() => Colors.transparent;
''');
  }

  Future<void> test_color_from_a_value_is_not_reported() async {
    await assertNoDiagnostics('''${_header}
Color f(String hex) => Color(int.parse(hex));
Color g(int value) => Color(value);
Color h(int alpha) => Color.fromARGB(alpha, 0, 0, 0);
''');
  }

  Future<void> test_cupertino_colors_and_kit_color_are_not_reported() async {
    await assertNoDiagnostics('''
import 'package:flutter/cupertino.dart';
import 'package:flutter/widgets.dart';
import 'package:kit_stub/kit.dart';

Color f() => CupertinoColors.systemGrey;
String g(BuildContext context) => context.kit.textSecondary;
''');
  }

  Future<void> test_colors_and_color_of_the_project_are_not_reported() async {
    await assertNoDiagnostics('''
class Colors {
  static const grey = 1;
}

class Color {
  const Color(int value);
}

const a = Colors.grey;
const b = Color(0xFF000000);
''');
  }

  Future<void> test_doc_comment_reference_is_not_reported() async {
    await assertNoDiagnostics('''${_header}
/// Painted with [Colors.grey].
void f() {}
''');
  }

  Future<void> test_ignore_for_file_drops_the_advice() async {
    await _assertIgnored('''// ignore_for_file: codestyle_lints/avoid_raw_color
${_header}
Color f() => Colors.grey;
''');
  }

  Future<void> test_ignore_on_the_line_above_drops_the_advice() async {
    await _assertIgnored('''${_header}
// ignore: codestyle_lints/avoid_raw_color
Color f() => Colors.grey;
''');
  }

  Future<void> test_without_the_enable_key_nothing_is_reported() async {
    _writeOptions('');
    await assertNoDiagnostics('''${_header}
Color f() => Colors.grey;
Color g() => const Color(0xFF1E1E1E);
''');
  }

  Future<void> test_generated_file_is_not_reported() async {
    final path = '$testPackageLibPath/colors.g.dart';
    newFile(path, '''${_header}
Color f() => Colors.grey;
''');
    await assertNoDiagnosticsInFile(path);
  }

  Future<void> test_file_with_generated_header_is_not_reported() async {
    await assertNoDiagnostics('''// GENERATED CODE - DO NOT MODIFY BY HAND
${_header}
Color f() => Colors.grey;
''');
  }
}
