import 'package:codestyle_lints/src/rules/prefer_callback_alias.dart';
import 'package:codestyle_lints/src/fixes/use_callback_alias.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(PreferCallbackAliasTest);
  });
}

const _header = '''
import 'package:flutter/widgets.dart';

BuildContext? context;

''';

@reflectiveTest
class PreferCallbackAliasTest extends CodestyleRuleTest {
  @override
  void setUp() {
    rule = PreferCallbackAlias();
    super.setUp();
    enableRule();
  }

  Future<void> test_spelled_out() async {
    await assertMarked('''
${_header}class A {
  A(this.a, this.b);

  final [!void Function()!] a;
  final [!Future<void> Function()?!] b;
}
''');
  }

  Future<void> test_other_types() async {
    await assertMarked('''
${_header}typedef Done = void Function();

class A {
  int Function()? a;
  void Function(int value)? b;
  Future<int> Function()? c;
  void Function<T>()? d;
  Done? e;

  void f(void g()) {}
}
''');
  }

  Future<void> test_without_flutter() async {
    await assertNoDiagnostics('void Function()? a;');
  }

  Future<void> test_fix_imports_the_alias() async {
    const code = '''
import 'package:flutter/widgets.dart';

BuildContext? context;
Future<void> Function()? a;
''';
    await assertFix(code, lint(code.indexOf('Future'), 'Future<void> Function()?'.length), (context) => UseCallbackAlias(context: context), '''
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

BuildContext? context;
AsyncCallback? a;
''');
  }
}
