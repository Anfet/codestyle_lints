import 'package:analyzer/src/diagnostic/diagnostic.dart' as diag; // ignore: implementation_imports
import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:codestyle_lints/src/fixes/use_package_import.dart';
import 'package:codestyle_lints/src/rules/avoid_parent_relative_import.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidParentRelativeImportTest);
  });
}

const _message = "Don't import a file through '..'.";
const _withoutPackage = "Import a file under lib/ through its 'package:' path.";

/// A reported URI string and the correction the diagnostic must carry.
///
/// [unresolved] is set for a target outside `lib/`: the analyzer of the test package also reports that URI as missing,
/// so the expectation names that error too.
class _Expect {
  const _Expect(this.uri, this.correction, {this.unresolved = false});

  final String uri;
  final String correction;
  final bool unresolved;
}

@reflectiveTest
class AvoidParentRelativeImportTest extends CodestyleRuleTest {
  @override
  void setUp() {
    rule = AvoidParentRelativeImport();
    super.setUp();
    for (final path in [
      'lib/domain/cart.dart',
      'lib/ui/widgets/x.dart',
      'lib/ui/cart/bloc/cart_bloc.dart',
      'lib/ui/cart/x.dart',
      'lib/io/x.dart',
      'lib/a/x.dart',
    ]) {
      newFile('$testPackageRootPath/$path', '');
    }
    newFile('$testPackageRootPath/lib/part_x.dart', "part of 'a/b.dart';\n");
    newFile('$testPackageRootPath/helpers/h.dart', '');
  }

  /// Writes [content] to [path] of the test package and checks the diagnostics of that file.
  ///
  /// The offsets are taken from the stored text: the in-memory file system keeps the line breaks of the platform.
  Future<void> _check(String path, String content, List<_Expect> expected) async {
    final full = '$testPackageRootPath/$path';
    final file = newFile(full, '$content// ignore_for_file: unused_import, duplicate_import\n');
    final stored = file.readAsStringSync();
    await assertDiagnosticsInFile(full, [
      for (final item in expected) ...[
        lint(
          stored.indexOf("'${item.uri}'"),
          item.uri.length + 2,
          messageContainsAll: [_message],
          correctionContains: item.correction,
        ),
        if (item.unresolved) error(diag.uriDoesNotExist, stored.indexOf("'${item.uri}'"), item.uri.length + 2),
      ],
    ]);
  }

  Future<void> test_parent_import_from_a_nested_file_gets_the_package_path() async {
    await _check(
      'lib/ui/cart/cart_screen.dart',
      "import '../../domain/cart.dart';\n",
      [_Expect('../../domain/cart.dart', "Try 'package:test/domain/cart.dart'.")],
    );
  }

  Future<void> test_parent_export_gets_the_package_path() async {
    await _check(
      'lib/ui/cart/cart_screen.dart',
      "export '../widgets/x.dart';\n",
      [_Expect('../widgets/x.dart', "Try 'package:test/ui/widgets/x.dart'.")],
    );
  }

  Future<void> test_parent_uri_of_a_conditional_import_is_reported_on_its_own_string() async {
    await _check(
      'lib/a/b.dart',
      "import 'x.dart' if (dart.library.io) '../io/x.dart';\n",
      [_Expect('../io/x.dart', "Try 'package:test/io/x.dart'.")],
    );
  }

  Future<void> test_target_outside_lib_is_reported_without_a_package_path() async {
    await _check(
      'lib/a.dart',
      "import '../helpers/h.dart';\n",
      [_Expect('../helpers/h.dart', _withoutPackage, unresolved: true)],
    );
  }

  Future<void> test_relative_import_without_parent_segment_is_not_reported() async {
    await _check(
      'lib/ui/cart/cart_screen.dart',
      "import 'bloc/cart_bloc.dart';\nimport './x.dart';\n",
      [],
    );
  }

  Future<void> test_file_outside_lib_is_not_reported() async {
    await _check('test/a_test.dart', "import '../helpers/h.dart';\n", []);
  }

  Future<void> test_part_directives_are_not_reported() async {
    await _check('lib/a/b.dart', "part '../part_x.dart';\n", []);
  }

  Future<void> test_fix_replaces_the_uri_with_the_package_path() async {
    const code = "import 'ui/../domain/cart.dart';\n// ignore_for_file: unused_import\n";
    await assertFix(
      code,
      lint(
        code.indexOf("'ui/"),
        "'ui/../domain/cart.dart'".length,
        messageContainsAll: [_message],
        correctionContains: "Try 'package:test/domain/cart.dart'.",
      ),
      (context) => UsePackageImport(context: context),
      "import 'package:test/domain/cart.dart';\n// ignore_for_file: unused_import\n",
    );
  }

  Future<void> test_target_outside_lib_gets_no_fix() async {
    const code = "import '../helpers/h.dart';\n// ignore_for_file: unused_import, uri_does_not_exist\n";
    await assertNoFix(
      code,
      lint(code.indexOf("'../"), "'../helpers/h.dart'".length, correctionContains: _withoutPackage),
      (context) => UsePackageImport(context: context),
    );
  }

  Future<void> test_disabled_rule_is_not_reported() async {
    newFile(analysisOptionsPath, '''
codestyle_lints:
  disable:
    - avoid_parent_relative_import
''');
    await assertNoDiagnostics("import 'ui/../domain/cart.dart';\n// ignore_for_file: unused_import\n");
  }
}
