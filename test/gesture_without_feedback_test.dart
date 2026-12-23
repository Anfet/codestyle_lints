import 'package:codestyle_lints/src/rules/gesture_without_feedback.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(GestureWithoutFeedbackTest);
  });
}

const _header = '''
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';

''';

@reflectiveTest
class GestureWithoutFeedbackTest extends CodestyleRuleTest {
  @override
  void setUp() {
    rule = GestureWithoutFeedback();
    super.setUp();
    enableRule();
  }

  Future<void> test_tap_without_feedback() async {
    await assertMarked('''
${_header}class Tile {
  Tile(this.onPick);

  final void Function() onPick;

  Widget build(BuildContext context) => Column(children: [
    GestureDetector([!onTap!]: () => onPick()),
    GestureDetector([!onTap!]: onPick),
    GestureDetector([!onTap!]: _open),
    GestureDetector([!onTap!]: 1 > 0 ? () => Feedback.forTap(context) : onPick),
  ]);

  void _open() {
    onPick();
  }
}
''');
  }

  Future<void> test_feedback_given_or_not_needed() async {
    await assertMarked('''
${_header}class Tile {
  Tile(this.onPick, this.node);

  final void Function() onPick;
  final FocusNode node;

  Widget build(BuildContext context) => Column(children: [
    GestureDetector(
      onTap: () {
        Feedback.forTap(context);
        onPick();
      },
    ),
    GestureDetector(onTap: Feedback.wrapForTap(onPick, context)),
    GestureDetector(onTap: () => _open(context)),
    GestureDetector(onTap: 1 > 0 ? null : () => _open(context)),
    GestureDetector(onTap: () {}),
    GestureDetector(onTap: () => node.unfocus()),
    GestureDetector(onTap: _dismiss),
    GestureDetector(onTap: () => node.requestFocus(FocusNode())),
    GestureDetector(onTap: null),
    GestureDetector(onLongPress: onPick),
    InkWell(onTap: onPick),
  ]);

  void _open(BuildContext context) {
    _feedback(context);
  }

  void _feedback(BuildContext context) => Feedback.forTap(context);

  void _dismiss() => node.unfocus();
}
''');
  }
}
