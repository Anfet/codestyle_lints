import 'package:codestyle_lints/src/rules/event_without_to_string.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(EventWithoutToStringTest);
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
class EventWithoutToStringTest extends CodestyleRuleTest {
  @override
  void setUp() {
    rule = EventWithoutToString();
    super.setUp();
    enableRule();
  }

  Future<void> test_parameters_without_toString() async {
    await assertMarked('''
${_header}class [!Reload!] extends Events {
  Reload(this.day);

  final int day;
}

class [!Direct!] implements BlocEvent {
  Direct(this.day);

  final int day;
}
''');
  }

  Future<void> test_described_or_without_parameters() async {
    await assertMarked('''
${_header}class Reload extends Events {
  Reload(this.day);

  final int day;

  @override
  String toString() => 'Reload(day: \$day)';
}

abstract class Described extends Events {
  @override
  String toString() => 'Described';
}

class Inherited extends Described {
  Inherited(this.day);

  final int day;
}

mixin Printable {
  @override
  String toString() => 'Printable';
}

class Mixed extends Events with Printable {
  Mixed(this.day);

  final int day;
}

class Close extends Events {
  static const day = 1;

  int get other => 2;
}

class Model {
  Model(this.day);

  final int day;
}
''');
  }
}
