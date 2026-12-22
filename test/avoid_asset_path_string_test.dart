import 'package:analyzer_testing/utilities/utilities.dart' show analysisOptionsContent;
import 'package:codestyle_lints/src/rules/avoid_asset_path_string.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidAssetPathStringTest);
  });
}

@reflectiveTest
class AvoidAssetPathStringTest extends CodestyleRuleTest {
  @override
  void setUp() {
    rule = AvoidAssetPathString();
    super.setUp();
    _writeOptions('codestyle_lints:\n  enable: [avoid_asset_path_string]\n');
  }

  /// Replaces the options of the test package: the plugin rule stays registered and [settings] is the project's own part.
  void _writeOptions(String settings) {
    newFile(analysisOptionsPath, analysisOptionsContent(rules: [rule.name]) + settings);
  }

  /// Asserts that [code] reports exactly the [literals], each found at its first occurrence.
  Future<void> _assertReported(String code, List<String> literals) => assertDiagnostics(code, [
    for (final literal in literals) lint(code.indexOf(literal), literal.length),
  ]);

  Future<void> test_argument_and_constant_are_reported_on_the_literal() async {
    await _assertReported(
      '''
void icon(String path) {}
void f() => icon('assets/vector/close.svg');
const logo = 'assets/images/logo.png';
''',
      ["'assets/vector/close.svg'", "'assets/images/logo.png'"],
    );
  }

  Future<void> test_interpolation_that_starts_with_assets_is_reported() async {
    await _assertReported(
      r'''
String f(String name) => 'assets/icons/$name.png';
String g(String id) => 'assets/mocks/cases/$id';
''',
      [r"'assets/icons/$name.png'", r"'assets/mocks/cases/$id'"],
    );
  }

  Future<void> test_accessor_of_assets_is_not_reported() async {
    await assertNoDiagnostics('''
class Assets {
  static const vector = _Vector();
}

class _Vector {
  const _Vector();

  String get close => '';
}

String f() => Assets.vector.close;
''');
  }

  Future<void> test_string_that_does_not_start_with_assets_is_not_reported() async {
    await assertNoDiagnostics(r'''
const url = 'https://x/assets/a.png';
const own = 'my_assets/x.png';
String f(String folder) => '$folder/assets/a.png';
''');
  }

  Future<void> test_folder_path_is_not_reported() async {
    await assertNoDiagnostics('''
const translations = 'assets/translations';
const mocks = 'assets/mocks/';
bool f(String path) => path.startsWith('assets/');
''');
  }

  Future<void> test_uri_of_a_directive_is_not_reported() async {
    newFile('$testPackageLibPath/assets/colors.dart', 'const red = 1;');
    await assertNoDiagnostics('''
export 'assets/colors.dart';
''');
  }

  Future<void> test_generated_assets_file_is_not_reported() async {
    final path = '$testPackageLibPath/generated/assets.gen.dart';
    newFile(path, "const close = 'assets/vector/close.svg';\n");
    await assertNoDiagnosticsInFile(path);
  }

  Future<void> test_g_file_is_not_reported() async {
    final path = '$testPackageLibPath/assets.g.dart';
    newFile(path, "const close = 'assets/vector/close.svg';\n");
    await assertNoDiagnosticsInFile(path);
  }

  Future<void> test_file_with_generated_header_is_not_reported() async {
    await assertNoDiagnostics('''// GENERATED CODE - DO NOT MODIFY BY HAND
const close = 'assets/vector/close.svg';
''');
  }

  Future<void> test_file_outside_lib_is_not_reported() async {
    final path = '$testPackageRootPath/test/icons_test.dart';
    newFile(path, "const close = 'assets/vector/close.svg';\n");
    await assertNoDiagnosticsInFile(path);
  }

  Future<void> test_without_the_enable_key_nothing_is_reported() async {
    _writeOptions('');
    await assertNoDiagnostics('''
const close = 'assets/vector/close.svg';
''');
  }
}
