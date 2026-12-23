import 'package:codestyle_lints/src/rules/avoid_quiet_catch.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidQuietCatchTest);
  });
}

const _header = '''
void warn(Object message) {}

void show(String message) {}

''';

@reflectiveTest
class AvoidQuietCatchTest extends CodestyleRuleTest {
  @override
  void setUp() {
    rule = AvoidQuietCatch();
    super.setUp();
    enableRule();
  }

  Future<void> test_value_without_a_trace() async {
    await assertMarked('''
${_header}int f() {
  try {
    return 1;
  } [!catch!] (_) {
    return 0;
  }
}

void g() {
  try {
    f();
  } on Object [!catch!] (_) {
    show('failed');
  }
}
''');
  }

  Future<void> test_kept_in_some_way() async {
    await assertMarked('''
${_header}int f0() {
  try {
    return 1;
  } catch (e) {
    show('\$e');
  }
  return 2;
}
int f1() {
  try {
    return 1;
  } catch (_) {
    warn('failed');
  }
  return 2;
}
int f2() {
  try {
    return 1;
  } catch (_) {
    rethrow;
  }
}
int f3() {
  try {
    return 1;
  } catch (_) {
    throw 'x';
  }
}
int f4() {
  try {
    return 1;
  } catch (_) {
    // The default is fine here.
    return 0;
  }
}
int f5() {
  try {
    return 1;
  } catch (_) {
    return 0; // the default
  }
}
int f6() {
  try {
    return 1;
  } on FormatException catch (_) {
    return 0;
  }
}
int f7() {
  try {
    return 1;
  } catch (_) {}
  return 2;
}
''');
  }
}
