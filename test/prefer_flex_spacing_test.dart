import 'package:codestyle_lints/src/rules/prefer_flex_spacing.dart';
import 'package:codestyle_lints/src/fixes/use_flex_spacing.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(PreferFlexSpacingTest);
  });
}

const _header = '''
import 'package:flutter/widgets.dart';
import 'package:flutter_commons/flutter_commons.dart';

''';

@reflectiveTest
class PreferFlexSpacingTest extends CodestyleRuleTest {
  @override
  void setUp() {
    rule = PreferFlexSpacing();
    super.setUp();
    enableRule();
  }

  Future<void> test_equal_gaps() async {
    await assertMarked('''
${_header}const a = [!Column!](children: [Widget(), SizedBox(height: 8), Widget(), SizedBox(height: 8), Widget()]);
const b = [!Row!](children: [Widget(), SizedBox(width: 4), Widget()]);
const c = [!Column!](children: [Widget(), VSpacer(8), Widget()]);
''');
  }

  Future<void> test_gaps_that_spacing_cannot_replace() async {
    await assertMarked('''
${_header}const a = Column(children: [Widget(), SizedBox(height: 8), Widget(), SizedBox(height: 4), Widget()]);
const b = Column(children: [Widget(), SizedBox(width: 8), Widget()]);
const c = Column(children: [SizedBox(height: 8), Widget(), Widget()]);
const d = Column(children: [Widget(), SizedBox(height: 8), Widget(), Widget()]);
const e = Column(spacing: 2, children: [Widget(), SizedBox(height: 8), Widget()]);
const f = Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Widget(), SizedBox(height: 8), Widget()]);
const g = Column(children: [Widget(), SizedBox(height: 8, child: Widget()), Widget()]);
const h = Column(children: [Widget(), SizedBox(height: 8), if (1 > 0) Widget()]);
const i = Row(children: [Widget(), VSpacer(8), Widget()]);
''');
  }

  Future<void> test_fix() async {
    const code = '''
import 'package:flutter/widgets.dart';

const a = Column(children: [Widget(), SizedBox(height: 8), Widget(), SizedBox(height: 8), Widget()]);
''';
    await assertFix(code, lint(code.indexOf('Column'), 6), (context) => UseFlexSpacing(context: context), '''
import 'package:flutter/widgets.dart';

const a = Column(spacing: 8, children: [Widget(), Widget(), Widget()]);
''');
  }
}
