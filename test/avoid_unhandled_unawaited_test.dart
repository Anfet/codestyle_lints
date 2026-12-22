import 'package:analyzer_testing/utilities/utilities.dart' show analysisOptionsContent;
import 'package:codestyle_lints/src/rules/avoid_unhandled_unawaited.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidUnhandledUnawaitedTest);
  });
}

@reflectiveTest
class AvoidUnhandledUnawaitedTest extends CodestyleRuleTest {
  @override
  void setUp() {
    rule = AvoidUnhandledUnawaited();
    super.setUp();
    _writeOptions('codestyle_lints:\n  enable: [avoid_unhandled_unawaited]\n');
  }

  /// Replaces the options of the test package: the plugin rule stays registered and [settings] is the project's own part.
  void _writeOptions(String settings) {
    newFile(analysisOptionsPath, analysisOptionsContent(rules: [rule.name]) + settings);
  }

  static const _header = '''
import 'dart:async';

// The mock SDK of the test has no onError or ignore of dart:async: the extension stands in for them.
extension on Future<void> {
  Future<void> onError(void Function(Object error, StackTrace stack) handler) => this;

  void ignore() {}
}

Future<void> save() async {}
Future<void> done() async {}
void warn(Object error) {}
''';

  Future<void> test_bare_future_is_reported_on_the_name() async {
    const code =
        '''
$_header
void f(Duration d, void Function() tick) {
  unawaited(save());
  unawaited(save().whenComplete(done));
  unawaited(Future.delayed(d, tick));
}
''';
    await assertDiagnostics(code, [
      lint(code.indexOf('unawaited(save());'), 'unawaited'.length),
      lint(code.indexOf('unawaited(save().whenComplete'), 'unawaited'.length),
      lint(code.indexOf('unawaited(Future.delayed'), 'unawaited'.length),
    ]);
  }

  Future<void> test_future_with_an_error_handler_is_not_reported() async {
    await assertNoDiagnostics('''
$_header
void f() {
  unawaited(save().catchError((Object e) => warn(e)));
  unawaited(save().onError((e, s) => warn(e)));
  unawaited(save().then((_) => done(), onError: warn));
  unawaited((save().catchError((Object e) => warn(e))));
}
''');
  }

  Future<void> test_ignore_is_not_reported() async {
    await assertNoDiagnostics('''
$_header
void f() {
  save().ignore();
}
''');
  }

  Future<void> test_prefixed_import_is_reported() async {
    const code = '''
import 'dart:async' as async;

Future<void> save() async {}
void f() => async.unawaited(save());
''';
    await assertDiagnostics(code, [lint(code.indexOf('unawaited(save())'), 'unawaited'.length)]);
  }

  Future<void> test_re_export_of_dart_async_is_reported() async {
    newFile('$testPackageLibPath/async_api.dart', "export 'dart:async';\n");
    const code = '''
import 'async_api.dart';

Future<void> save() async {}
void f() => unawaited(save());
''';
    await assertDiagnostics(code, [lint(code.indexOf('unawaited(save())'), 'unawaited'.length)]);
  }

  Future<void> test_own_unawaited_is_not_reported() async {
    await assertNoDiagnostics('''
Future<void> save() async {}

void unawaited(Future<void> future) {}

void f() => unawaited(save());
''');
  }

  Future<void> test_without_the_enable_key_nothing_is_reported() async {
    _writeOptions('');
    await assertNoDiagnostics('''
$_header
void f() => unawaited(save());
''');
  }
}
