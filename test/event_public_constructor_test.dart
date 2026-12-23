import 'package:codestyle_lints/src/rules/event_public_constructor.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(EventPublicConstructorTest);
  });
}

const _header = '''
import 'package:flutter_commons/flutter_commons.dart';

sealed class Events implements BlocEvent {
  const Events();
  const Events._();
}

''';

@reflectiveTest
class EventPublicConstructorTest extends CodestyleRuleTest {
  @override
  void setUp() {
    rule = EventPublicConstructor();
    super.setUp();
    enableRule();
  }

  Future<void> test_public_and_implicit() async {
    await assertMarked('''
${_header}class Reload extends Events {
  const [!Reload!](this.day);

  final int day;
}

class [!Close!] extends Events {}

class Named extends Events {
  Named._() : super._();

  [!Named.other!]() : super._();
}
''');
  }

  Future<void> test_private_abstract_direct_or_no_event() async {
    await assertMarked('''
${_header}class Reload extends Events {
  const Reload._() : super._();
}

class _Hidden extends Events {}

abstract class Base extends Events {}

class Direct implements BlocEvent {}

class Other {}

class Sub extends Other {}

final hidden = _Hidden();
''');
  }
}
