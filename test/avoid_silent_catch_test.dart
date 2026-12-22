import 'package:analyzer/src/diagnostic/diagnostic.dart' as diag; // ignore: implementation_imports
import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:codestyle_lints/src/rules/avoid_silent_catch.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidSilentCatchTest);
  });
}

@reflectiveTest
class AvoidSilentCatchTest extends CodestyleRuleTest {
  @override
  void setUp() {
    rule = AvoidSilentCatch();
    super.setUp();
  }

  Future<void> test_empty_catch_with_underscore_reports_catch_keyword() async {
    const code = '''
void a() {}

void f() {
  try {
    a();
  } catch (_) {}
}
''';
    await assertDiagnostics(code, [lint(code.indexOf('catch'), 'catch'.length)]);
  }

  Future<void> test_on_type_catch_with_underscore_reports_catch_keyword() async {
    const code = '''
void f() {
  try {
    int.parse('x');
  } on FormatException catch (_) {}
}
''';
    await assertDiagnostics(code, [lint(code.indexOf('catch'), 'catch'.length)]);
  }

  Future<void> test_underscore_name_of_two_underscores_reports() async {
    const code = '''
void f() {
  try {
    int.parse('x');
  } catch (__, _) {}
}
''';
    await assertDiagnostics(code, [
      lint(code.indexOf('catch'), 'catch'.length),
      error(diag.unusedCatchStack, code.indexOf('_) {}'), 1),
    ]);
  }

  Future<void> test_stack_trace_parameter_does_not_change_result() async {
    const code = '''
void f() {
  try {
    int.parse('x');
  } catch (_, stack) {}
}
''';
    await assertDiagnostics(code, [
      lint(code.indexOf('catch'), 'catch'.length),
      error(diag.unusedCatchStack, code.indexOf('stack'), 'stack'.length),
    ]);
  }

  Future<void> test_comment_above_catch_does_not_count() async {
    const code = '''
void f() {
  try {
    int.parse('x');
  // reason
  } catch (_) {}
}
''';
    await assertDiagnostics(code, [lint(code.indexOf('catch'), 'catch'.length)]);
  }

  Future<void> test_comment_after_closing_brace_does_not_count() async {
    const code = '''
void f() {
  try {
    int.parse('x');
  } catch (_) {} // reason
}
''';
    await assertDiagnostics(code, [lint(code.indexOf('catch'), 'catch'.length)]);
  }

  Future<void> test_block_comment_inside_braces_is_not_reported() async {
    await assertNoDiagnostics('''
void f() {
  try {
    int.parse('x');
  } catch (_) { /* invalid input is ignored by design */ }
}
''');
  }

  Future<void> test_line_comment_inside_braces_is_not_reported() async {
    await assertNoDiagnostics('''
void f() {
  try {
    int.parse('x');
  } catch (_) {
    // reason
  }
}
''');
  }

  Future<void> test_statement_in_block_is_not_reported() async {
    await assertNoDiagnostics('''
void f() {
  try {
    int.parse('x');
  } catch (_) {
    print('x');
  }
}
''');
  }

  Future<void> test_named_exception_parameter_is_not_reported() async {
    await assertNoDiagnostics('''
void f() {
  try {
    int.parse('x');
  } catch (e) {}
}
''');
  }

  Future<void> test_on_clause_without_catch_is_not_reported() async {
    await assertNoDiagnostics('''
void f() {
  try {
    int.parse('x');
  } on FormatException {}
}
''');
  }
}
