import 'package:codestyle_lints/src/fixes/add_const_from_environment.dart';
import 'package:codestyle_lints/src/rules/const_from_environment.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(ConstFromEnvironmentTest);
  });
}

@reflectiveTest
class ConstFromEnvironmentTest extends CodestyleRuleTest {
  @override
  void setUp() {
    rule = ConstFromEnvironment();
    super.setUp();
  }

  Future<void> test_string_from_environment_without_const_reports_and_adds_const() async {
    const code = '''
String load() => String.fromEnvironment('A');
''';
    await assertFix(
      code,
      lint(
        code.indexOf('fromEnvironment'),
        'fromEnvironment'.length,
        messageContainsAll: ["'String.fromEnvironment' works only in a constant context."],
        correctionContains: "Try adding 'const'.",
      ),
      (context) => AddConstFromEnvironment(context: context),
      '''
String load() => const String.fromEnvironment('A');
''',
    );
  }

  Future<void> test_bool_has_environment_in_if_reports_and_adds_const() async {
    const code = '''
void load() {
  if (bool.hasEnvironment('X')) {}
}
''';
    await assertFix(
      code,
      lint(
        code.indexOf('hasEnvironment'),
        'hasEnvironment'.length,
        messageContainsAll: ["'bool.hasEnvironment' works only in a constant context."],
      ),
      (context) => AddConstFromEnvironment(context: context),
      '''
void load() {
  if (const bool.hasEnvironment('X')) {}
}
''',
    );
  }

  Future<void> test_int_from_environment_with_named_default_reports_and_adds_const() async {
    const code = '''
int load() => int.fromEnvironment('N', defaultValue: 3);
''';
    await assertFix(
      code,
      lint(
        code.indexOf('fromEnvironment'),
        'fromEnvironment'.length,
        messageContainsAll: ["'int.fromEnvironment' works only in a constant context."],
      ),
      (context) => AddConstFromEnvironment(context: context),
      '''
int load() => const int.fromEnvironment('N', defaultValue: 3);
''',
    );
  }

  Future<void> test_const_variable_argument_reports_and_adds_const() async {
    const code = '''
const apiKey = 'API_URL';

String load() => String.fromEnvironment(apiKey);
''';
    await assertFix(
      code,
      lint(code.indexOf('fromEnvironment'), 'fromEnvironment'.length),
      (context) => AddConstFromEnvironment(context: context),
      '''
const apiKey = 'API_URL';

String load() => const String.fromEnvironment(apiKey);
''',
    );
  }

  Future<void> test_constant_expression_argument_reports_and_adds_const() async {
    const code = '''
int load() => int.fromEnvironment('N', defaultValue: -1);
''';
    await assertFix(
      code,
      lint(code.indexOf('fromEnvironment'), 'fromEnvironment'.length),
      (context) => AddConstFromEnvironment(context: context),
      '''
int load() => const int.fromEnvironment('N', defaultValue: -1);
''',
    );
  }

  Future<void> test_new_keyword_is_replaced_with_const() async {
    const code = '''
String load() => new String.fromEnvironment('A');
''';
    await assertFix(
      code,
      lint(code.indexOf('fromEnvironment'), 'fromEnvironment'.length),
      (context) => AddConstFromEnvironment(context: context),
      '''
String load() => const String.fromEnvironment('A');
''',
    );
  }

  Future<void> test_dot_shorthand_reports_and_adds_const() async {
    const code = '''
String load() => .fromEnvironment('A');
''';
    await assertFix(
      code,
      lint(code.indexOf('fromEnvironment'), 'fromEnvironment'.length, messageContainsAll: ["'String.fromEnvironment'"]),
      (context) => AddConstFromEnvironment(context: context),
      '''
String load() => const .fromEnvironment('A');
''',
    );
  }

  Future<void> test_non_constant_argument_reports_without_fix() async {
    const code = '''
String load(String name) => String.fromEnvironment(name);
''';
    await assertNoFix(
      code,
      lint(code.indexOf('fromEnvironment'), 'fromEnvironment'.length),
      (context) => AddConstFromEnvironment(context: context),
    );
  }

  Future<void> test_explicit_const_is_not_reported() async {
    const code = '''
void load() {
  final a = const String.fromEnvironment('A');
}
''';
    await assertDiagnostics(code, []);
  }

  Future<void> test_const_variable_is_not_reported() async {
    const code = '''
const a = String.fromEnvironment('A');
''';
    await assertDiagnostics(code, []);
  }

  Future<void> test_static_const_field_is_not_reported() async {
    const code = '''
class Config {
  static const a = String.fromEnvironment('A');
}
''';
    await assertDiagnostics(code, []);
  }

  Future<void> test_const_collection_element_is_not_reported() async {
    const code = '''
void load() {
  const list = [String.fromEnvironment('A')];
}
''';
    await assertDiagnostics(code, []);
  }

  Future<void> test_const_constructor_argument_is_not_reported() async {
    const code = '''
class Holder {
  const Holder(this.value);

  final String value;
}

const holder = Holder(String.fromEnvironment('A'));
''';
    await assertDiagnostics(code, []);
  }

  Future<void> test_const_default_parameter_value_is_not_reported() async {
    const code = '''
void load({String u = const String.fromEnvironment('U')}) {}
''';
    await assertDiagnostics(code, []);
  }

  Future<void> test_annotation_argument_is_not_reported() async {
    const code = '''
@Deprecated(String.fromEnvironment('A'))
void old() {}
''';
    await assertDiagnostics(code, []);
  }

  Future<void> test_from_environment_of_another_class_is_not_reported() async {
    const code = '''
class Env {
  Env.fromEnvironment(String name);

  static String hasEnvironment(String name) => name;
}

void load() {
  final e = Env.fromEnvironment('A');
  final h = Env.hasEnvironment('B');
}
''';
    await assertDiagnostics(code, []);
  }
}
