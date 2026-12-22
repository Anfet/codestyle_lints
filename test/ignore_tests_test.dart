import 'package:analyzer_testing/utilities/utilities.dart' show analysisOptionsContent;
import 'package:codestyle_lints/src/rules/avoid_silent_catch.dart';
import 'package:codestyle_lints/src/settings.dart';
import 'package:test/test.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'rule_test_base.dart';

// One line: the file system of the test harness rewrites line ends on Windows, which would move the offsets.
const _code = "void f() { try { int.parse('x'); } catch (_) {} }";

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(IgnoreTestsTest);
  });

  test('ignoresTests is false only for the bool false', () {
    expect(ignoresTests('codestyle_lints:\n  ignore_tests: false\n'), isFalse);
    expect(ignoresTests('codestyle_lints:\n  ignore_tests: no thanks\n'), isTrue);
    expect(ignoresTests('codestyle_lints:\n'), isTrue);
    expect(ignoresTests('codestyle_lints: ['), isTrue);
    expect(ignoresTests(null), isTrue);
  });
}

@reflectiveTest
class IgnoreTestsTest extends CodestyleRuleTest {
  @override
  void setUp() {
    rule = AvoidSilentCatch();
    super.setUp();
  }

  Future<void> test_test_folders_are_not_checked_by_default() async {
    for (final folder in ['test', 'integration_test', 'test_driver']) {
      final path = '$testPackageRootPath/$folder/a_test.dart';
      newFile(path, _code);
      await assertNoDiagnosticsInFile(path);
    }
  }

  Future<void> test_lib_is_checked() async {
    await assertDiagnostics(_code, [lint(_code.indexOf('catch'), 'catch'.length)]);
  }

  Future<void> test_tests_are_checked_with_the_key_false() async {
    _options('  ignore_tests: false\n');
    final path = '$testPackageRootPath/test/a_test.dart';
    newFile(path, _code);
    await assertDiagnosticsInFile(path, [lint(_code.indexOf('catch'), 'catch'.length)]);
  }

  void _options(String extra) => newFile(analysisOptionsPath, '${analysisOptionsContent(rules: [rule.name])}codestyle_lints:\n$extra');
}
