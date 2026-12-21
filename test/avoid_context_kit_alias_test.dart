import 'package:codestyle_lints/src/rules/avoid_context_kit_alias.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidContextKitAliasTest);
  });
}

const _header = '''
import 'package:flutter/widgets.dart';
import 'package:kit_stub/kit.dart';
''';

@reflectiveTest
class AvoidContextKitAliasTest extends CodestyleRuleTest {
  @override
  void setUp() {
    rule = AvoidContextKitAlias();
    super.setUp();
  }

  Future<void> test_final_alias_in_method_reports_declaration() async {
    const code = '''${_header}
void build(BuildContext context) {
  final kit = context.kit;
}
''';
    await assertDiagnostics(code, [lint(code.indexOf('kit = '), 'kit'.length)]);
  }

  Future<void> test_var_alias_reports() async {
    const code = '''${_header}
void build(BuildContext context) {
  var kit = context.kit;
}
''';
    await assertDiagnostics(code, [lint(code.indexOf('kit = '), 'kit'.length)]);
  }

  Future<void> test_typed_alias_reports() async {
    const code = '''${_header}
void build(BuildContext context) {
  UiKit kit = context.kit;
}
''';
    await assertDiagnostics(code, [lint(code.indexOf('kit = '), 'kit'.length)]);
  }

  Future<void> test_state_context_alias_reports() async {
    const code = '''${_header}
class Screen extends State<int> {
  void build() {
    final kit = context.kit;
  }
}
''';
    await assertDiagnostics(code, [lint(code.indexOf('kit = '), 'kit'.length)]);
  }

  Future<void> test_alias_in_closure_reports() async {
    const code = '''${_header}
void build(BuildContext context) {
  void paint() {
    final kit = context.kit;
  }
}
''';
    await assertDiagnostics(code, [lint(code.indexOf('kit = '), 'kit'.length)]);
  }

  Future<void> test_member_read_through_kit_is_not_reported() async {
    await assertNoDiagnostics('''${_header}
void build(BuildContext context) {
  final color = context.kit.textSecondary;
  final asset = context.kit.signInShowcase;
}
''');
  }

  Future<void> test_kit_getter_of_other_type_is_not_reported() async {
    await assertNoDiagnostics('''${_header}
void build(Controller controller, BuildContext context) {
  final kit = controller.kit;
}
''');
  }

  Future<void> test_kit_used_without_local_variable_is_not_reported() async {
    await assertNoDiagnostics('''${_header}
void build(BuildContext context) {
  paint(context.kit);
  final text = context.kit.textSecondary;
}

void paint(UiKit kit) {}
''');
  }
}
