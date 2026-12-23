import 'package:codestyle_lints/src/rules/avoid_single_child_flex.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidSingleChildFlexTest);
  });
}

const _header = '''
import 'package:flutter/widgets.dart';

''';

@reflectiveTest
class AvoidSingleChildFlexTest extends CodestyleRuleTest {
  @override
  void setUp() {
    rule = AvoidSingleChildFlex();
    super.setUp();
    enableRule();
  }

  Future<void> test_single_child() async {
    await assertMarked('''
${_header}const a = [!Column!](children: [Widget()]);
const b = [!Row!](children: [SizedBox()]);
const c = Row(children: [Expanded(child: Widget())]);
const d = Row(children: [Flexible(child: Widget())]);
const e = Column(children: [Spacer()]);
const f = Column(children: [if (1 > 0) Widget()]);
const g = Column(children: [Widget(), Widget()]);
const h = Column(children: []);
''');
  }
}
