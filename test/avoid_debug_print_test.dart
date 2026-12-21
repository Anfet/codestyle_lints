import 'package:codestyle_lints/src/rules/avoid_debug_print.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidDebugPrintTest);
  });
}

const _header = '''
import 'package:flutter/foundation.dart';
''';

@reflectiveTest
class AvoidDebugPrintTest extends CodestyleRuleTest {
  @override
  void setUp() {
    rule = AvoidDebugPrint();
    super.setUp();
  }

  Future<void> test_debug_print_call_reports_name_with_logger_advice() async {
    const code = '''${_header}
void load(String id) {
  debugPrint('loaded \$id');
}
''';
    await assertDiagnostics(
      code,
      [
        lint(
          code.indexOf('debugPrint('),
          'debugPrint'.length,
          messageContainsAll: ["Don't print with 'debugPrint'."],
        ),
      ],
    );
  }

  Future<void> test_debug_print_from_material_reports() async {
    const code = '''
import 'package:flutter/material.dart';

void load() {
  debugPrint('loaded');
}
''';
    await assertDiagnostics(code, [lint(code.indexOf('debugPrint('), 'debugPrint'.length)]);
  }

  Future<void> test_prefixed_import_call_reports_name() async {
    const code = '''
import 'package:flutter/foundation.dart' as f;

void load() {
  f.debugPrint('loaded');
}
''';
    await assertDiagnostics(code, [lint(code.indexOf('debugPrint('), 'debugPrint'.length)]);
  }

  Future<void> test_call_with_named_argument_in_closure_reports() async {
    const code = '''${_header}
void load(List<String> items) {
  items.forEach((item) {
    debugPrint(item, wrapWidth: 80);
  });
}
''';
    await assertDiagnostics(code, [lint(code.indexOf('debugPrint('), 'debugPrint'.length)]);
  }

  Future<void> test_method_of_own_class_is_not_reported() async {
    await assertNoDiagnostics('''
class Logger {
  void debugPrint(String message) {}
}

void load(Logger logger) {
  logger.debugPrint('loaded');
}
''');
  }

  Future<void> test_local_function_and_parameter_named_debug_print_are_not_reported() async {
    await assertNoDiagnostics('''
void load(void Function(String) debugPrint) {
  debugPrint('loaded');
  void debugPrint2(String message) {}
  debugPrint2('loaded');
}
''');
  }

  Future<void> test_top_level_debug_print_of_another_package_is_not_reported() async {
    await assertNoDiagnostics('''
import 'package:log_stub/log.dart';

void load() {
  debugPrint('loaded');
}
''');
  }

  Future<void> test_assignment_to_debug_print_is_not_reported() async {
    await assertNoDiagnostics('''${_header}
void mute() {
  debugPrint = (message, {wrapWidth}) {};
}
''');
  }

  Future<void> test_read_without_call_is_not_reported() async {
    await assertNoDiagnostics('''${_header}
void save() {
  final previous = debugPrint;
}
''');
  }

  Future<void> test_print_is_not_reported() async {
    await assertNoDiagnostics('''
void load(String id) {
  print('loaded \$id');
}
''');
  }

  Future<void> test_ignore_comment_on_the_line_above_is_not_reported() async {
    await assertNoDiagnostics('''${_header}
void load(String id) {
  // The agent test runner reads these lines from the device log.
  // ignore: avoid_debug_print
  debugPrint('loaded \$id');
}
''');
  }

  Future<void> test_ignore_of_another_rule_on_the_line_above_reports() async {
    const code = '''${_header}
void load(String id) {
  // ignore: avoid_print
  debugPrint('loaded \$id');
}
''';
    await assertDiagnostics(code, [lint(code.indexOf('debugPrint('), 'debugPrint'.length)]);
  }

  Future<void> test_disabled_rule_is_not_reported() async {
    newFile(analysisOptionsPath, '''
codestyle_lints:
  disable:
    - avoid_debug_print
''');
    await assertNoDiagnostics('''${_header}
void load(String id) {
  debugPrint('loaded \$id');
}
''');
  }
}
