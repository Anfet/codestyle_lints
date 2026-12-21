import 'package:analyzer_testing/utilities/utilities.dart' show analysisOptionsContent;
import 'package:codestyle_lints/src/rules/import_boundaries.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ImportBoundariesTest);
  });
}

/// The pilot map of the FitPlus App: a Bloc must not import `lib/data`. The package under test is named `test`.
const _blocDataMap = '''
codestyle_lints:
  import_boundaries:
    - name: bloc-data
      from: [lib/ui/**/bloc/**, lib/ui/**/*_bloc.dart]
      deny: [lib/data/**]
      hint: Try a domain interactor or model from lib/domain.
''';

const _blocFile = 'lib/ui/billing/bloc/billing_bloc.dart';
const _dataTarget = 'lib/data/billing/billing_exception.dart';
const _blocDataMessage = "Don't import 'lib/data/billing/billing_exception.dart' here (import boundary 'bloc-data').";
const _blocDataHint = 'Try a domain interactor or model from lib/domain.';

@reflectiveTest
class ImportBoundariesTest extends CodestyleRuleTest {
  @override
  void setUp() {
    rule = ImportBoundaries();
    newPackage('timezone').addFile('lib/data/latest.dart', '');
    newPackage('cloud_firestore').addFile('lib/cloud_firestore.dart', 'class GeoPoint {}');
    newPackage('http_stub').addFile('lib/http.dart', '');
    super.setUp();
    for (final path in [
      _dataTarget,
      'lib/domain/billing_interactor.dart',
      'lib/data/mock/billing_mock.dart',
      'lib/ui/widgets/button.dart',
      'lib/ui/home/home_screen.dart',
      'lib/theme/theme.dart',
    ]) {
      newFile('$testPackageRootPath/$path', '');
    }
  }

  /// Replaces the options of the test package: the rule stays enabled and [settings] is the project's own part.
  void _writeOptions(String settings) {
    newFile(analysisOptionsPath, analysisOptionsContent(rules: [rule.name]) + settings);
  }

  /// Writes [content] to [path] of the test package and checks the diagnostics of that file.
  ///
  /// The offsets are taken from the stored text: the in-memory file system keeps the line breaks of the platform.
  Future<void> _check(String path, String content, List<_Expect> expected) async {
    final full = '$testPackageRootPath/$path';
    final file = newFile(full, '$content// ignore_for_file: unused_import, duplicate_import\n');
    final stored = file.readAsStringSync();
    await assertDiagnosticsInFile(full, [
      for (final item in expected)
        lint(
          stored.indexOf("'${item.uri}'"),
          item.uri.length + 2,
          messageContainsAll: [?item.message],
          correctionContains: item.correction,
        ),
    ]);
  }

  Future<void> test_package_import_of_denied_target_is_reported_with_the_hint() async {
    _writeOptions(_blocDataMap);
    const content = "import 'package:test/data/billing/billing_exception.dart';\n";
    await _check(_blocFile, content, [
      _Expect('package:test/data/billing/billing_exception.dart', _blocDataMessage, _blocDataHint),
    ]);
  }

  Future<void> test_relative_import_of_the_same_target_gives_the_same_text() async {
    _writeOptions(_blocDataMap);
    const content = "import '../../../data/billing/billing_exception.dart';\n";
    await _check(_blocFile, content, [
      _Expect('../../../data/billing/billing_exception.dart', _blocDataMessage, _blocDataHint),
    ]);
  }

  Future<void> test_reported_line_and_column_are_those_of_the_uri() async {
    _writeOptions(_blocDataMap);
    const content = "import 'dart:async';\n\nimport 'package:test/data/billing/billing_exception.dart';\n";
    await _check(_blocFile, content, [
      _Expect('package:test/data/billing/billing_exception.dart'),
    ]);
  }

  Future<void> test_domain_import_in_the_same_file_is_not_reported() async {
    _writeOptions(_blocDataMap);
    await _check(_blocFile, '''
import 'package:test/domain/billing_interactor.dart';
import '../../../domain/billing_interactor.dart';
''', []);
  }

  Future<void> test_denied_and_allowed_imports_in_one_file_report_only_the_denied() async {
    _writeOptions(_blocDataMap);
    const content = '''
import 'package:test/domain/billing_interactor.dart';
import 'package:test/data/billing/billing_exception.dart';
''';
    await _check(_blocFile, content, [
      _Expect('package:test/data/billing/billing_exception.dart', _blocDataMessage, _blocDataHint),
    ]);
  }

  Future<void> test_data_of_another_package_is_not_the_own_data_folder() async {
    _writeOptions(_blocDataMap);
    await _check(_blocFile, "import 'package:timezone/data/latest.dart';\n", []);
  }

  Future<void> test_state_file_in_a_bloc_folder_is_reported() async {
    _writeOptions(_blocDataMap);
    const content = "import 'package:test/data/billing/billing_exception.dart';\n";
    await _check('lib/ui/work_benefit/bloc/work_benefit_state.dart', content, [
      _Expect('package:test/data/billing/billing_exception.dart', _blocDataMessage, _blocDataHint),
    ]);
  }

  Future<void> test_bloc_file_outside_a_bloc_folder_is_reported_by_the_second_pattern() async {
    _writeOptions(_blocDataMap);
    const content = "import 'package:test/data/billing/billing_exception.dart';\n";
    await _check('lib/ui/billing/change_plan/change_plan_bloc.dart', content, [
      _Expect('package:test/data/billing/billing_exception.dart', _blocDataMessage, _blocDataHint),
    ]);
  }

  Future<void> test_file_outside_from_is_not_reported() async {
    _writeOptions(_blocDataMap);
    await _check('lib/ui/home/widgets/x.dart', "import 'package:test/data/billing/billing_exception.dart';\n", []);
  }

  Future<void> test_source_under_except_is_not_reported() async {
    _writeOptions('''
codestyle_lints:
  import_boundaries:
    - name: bloc-data
      from: lib/ui/**/bloc/**
      except: [lib/ui/config/**]
      deny: lib/data/**
''');
    await _check('lib/ui/config/bloc/config_bloc.dart', "import 'package:test/data/billing/billing_exception.dart';\n", []);
    const content = "import 'package:test/data/billing/billing_exception.dart';\n";
    await _check(_blocFile, content, [
      _Expect(
        'package:test/data/billing/billing_exception.dart',
        _blocDataMessage,
        "Try importing it from a layer that 'bloc-data' allows.",
      ),
    ]);
  }

  Future<void> test_target_under_allow_is_not_reported() async {
    _writeOptions('''
codestyle_lints:
  import_boundaries:
    - name: bloc-data
      from: lib/ui/**/bloc/**
      deny: lib/data/**
      allow: lib/data/**/mock/**
      hint: Try a domain interactor.
''');
    await _check(_blocFile, "import 'package:test/data/mock/billing_mock.dart';\n", []);
    await _check('lib/ui/billing/bloc/other_bloc.dart', "import '../../../data/mock/billing_mock.dart';\n", []);
  }

  Future<void> test_export_is_not_checked() async {
    _writeOptions(_blocDataMap);
    await _check(_blocFile, "export 'package:test/data/billing/billing_exception.dart';\n", []);
  }

  Future<void> test_conditional_import_uri_is_not_checked() async {
    _writeOptions(_blocDataMap);
    await _check(
      _blocFile,
      "import 'package:test/domain/billing_interactor.dart' if (dart.library.io) 'package:test/data/billing/billing_exception.dart';\n",
      [],
    );
  }

  Future<void> test_no_map_reports_nothing() async {
    await _check(_blocFile, "import 'package:test/data/billing/billing_exception.dart';\n", []);
  }

  Future<void> test_options_without_the_map_report_nothing() async {
    _writeOptions('codestyle_lints:\n  disable: []\n');
    await _check(_blocFile, "import 'package:test/data/billing/billing_exception.dart';\n", []);
  }

  Future<void> test_entry_without_deny_is_skipped_and_the_next_entry_works() async {
    _writeOptions('''
codestyle_lints:
  import_boundaries:
    - name: no-deny
      from: lib/ui/**
    - name: bad-type
      from: 42
      deny: lib/data/**
    - 'not a map'
    - name: bloc-data
      from: lib/ui/**/bloc/**
      deny: lib/data/**
      hint: Try a domain interactor or model from lib/domain.
''');
    const content = "import 'package:test/data/billing/billing_exception.dart';\n";
    await _check(_blocFile, content, [
      _Expect('package:test/data/billing/billing_exception.dart', _blocDataMessage, _blocDataHint),
    ]);
  }

  Future<void> test_broken_yaml_reports_nothing() async {
    _writeOptions('codestyle_lints:\n  import_boundaries: [unclosed\n');
    await _check(_blocFile, "import 'package:test/data/billing/billing_exception.dart';\n", []);
  }

  Future<void> test_disabled_rule_is_not_reported_though_the_map_is_there() async {
    _writeOptions('$_blocDataMap  disable:\n    - import_boundaries\n');
    await _check(_blocFile, "import 'package:test/data/billing/billing_exception.dart';\n", []);
  }

  Future<void> test_other_disabled_rule_keeps_the_boundaries() async {
    _writeOptions('$_blocDataMap  disable:\n    - avoid_debug_print\n');
    const content = "import 'package:test/data/billing/billing_exception.dart';\n";
    await _check(_blocFile, content, [
      _Expect('package:test/data/billing/billing_exception.dart', _blocDataMessage, _blocDataHint),
    ]);
  }

  Future<void> test_first_matching_entry_names_the_boundary() async {
    _writeOptions('''
codestyle_lints:
  import_boundaries:
    - name: first
      from: lib/ui/**
      deny: lib/data/**
      hint: First hint.
    - name: second
      from: lib/ui/**/bloc/**
      deny: lib/data/**
      hint: Second hint.
''');
    const content = "import 'package:test/data/billing/billing_exception.dart';\n";
    await _check(_blocFile, content, [
      _Expect('package:test/data/billing/billing_exception.dart', "(import boundary 'first')", 'First hint.'),
    ]);
  }

  Future<void> test_domain_must_not_import_firebase_packages() async {
    _writeOptions('''
codestyle_lints:
  import_boundaries:
    - name: domain-firebase
      from: lib/domain/**
      deny: [package:cloud_firestore/**, package:firebase_core/**, package:cloud_functions/**]
      hint: Try a data-layer repository behind a domain interface.
''');
    const content = "import 'package:cloud_firestore/cloud_firestore.dart';\n";
    await _check('lib/domain/geo_interactor.dart', content, [
      _Expect(
        'package:cloud_firestore/cloud_firestore.dart',
        "Don't import 'package:cloud_firestore/cloud_firestore.dart' here (import boundary 'domain-firebase').",
        'Try a data-layer repository behind a domain interface.',
      ),
    ]);
    await _check('lib/domain/other_interactor.dart', "import 'package:http_stub/http.dart';\nimport 'dart:async';\n", []);
  }

  Future<void> test_shared_layer_must_not_import_screens_except_widgets() async {
    _writeOptions('''
codestyle_lints:
  import_boundaries:
    - name: shared-layer
      from: [lib/ui/widgets/**, lib/theme/**, lib/utils/**]
      deny: lib/ui/**
      allow: lib/ui/widgets/**
''');
    const content = "import 'package:test/ui/home/home_screen.dart';\n";
    await _check('lib/theme/colors.dart', content, [
      _Expect(
        'package:test/ui/home/home_screen.dart',
        "Don't import 'lib/ui/home/home_screen.dart' here (import boundary 'shared-layer').",
        "Try importing it from a layer that 'shared-layer' allows.",
      ),
    ]);
    await _check('lib/theme/widgets_user.dart', "import 'package:test/ui/widgets/button.dart';\n", []);
    await _check('lib/ui/widgets/card.dart', "import '../home/home_screen.dart';\nimport 'button.dart';\n", [
      _Expect('../home/home_screen.dart'),
    ]);
  }

  Future<void> test_dart_library_can_be_denied_by_name() async {
    _writeOptions('''
codestyle_lints:
  import_boundaries:
    - name: no-io
      from: lib/domain/**
      deny: dart:io
''');
    const content = "import 'dart:io';\n";
    await _check('lib/domain/io_interactor.dart', content, [
      _Expect('dart:io', "Don't import 'dart:io' here (import boundary 'no-io').", "Try importing it from a layer that 'no-io' allows."),
    ]);
  }
}

/// A diagnostic expected on the string of the import URI [uri], with the parts of its text to find.
class _Expect {
  const _Expect(this.uri, [this.message, this.correction]);

  final String uri;
  final String? message;
  final String? correction;
}
