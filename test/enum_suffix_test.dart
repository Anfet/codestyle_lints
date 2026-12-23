import 'package:codestyle_lints/src/rules/enum_suffix.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(EnumSuffixTest);
  });
}

@reflectiveTest
class EnumSuffixTest extends CodestyleRuleTest {
  @override
  void setUp() {
    rule = EnumSuffix();
    super.setUp();
    enableRule();
  }

  Future<void> test_name_without_suffix() async {
    await assertMarked('''
enum [!Status!] { on }

enum [!_Tab!] { one }

enum StatusEnum { on }

class Use {
  final tab = _Tab.one;
}
''');
  }
}
