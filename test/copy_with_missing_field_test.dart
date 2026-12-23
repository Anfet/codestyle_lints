import 'package:codestyle_lints/src/rules/copy_with_missing_field.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(CopyWithMissingFieldTest);
  });
}

@reflectiveTest
class CopyWithMissingFieldTest extends CodestyleRuleTest {
  @override
  void setUp() {
    rule = CopyWithMissingField();
    super.setUp();
  }

  Future<void> test_optional_parameter_not_passed() async {
    await assertMarked('''
class Order {
  Order({required this.id, this.phone, this.note = ''});

  final int id;
  final String? phone;
  final String note;

  Order [!copyWith!]({int? id, String? note}) => Order(id: id ?? this.id, note: note ?? this.note);
}
''');
  }

  Future<void> test_inherited_positional_and_private() async {
    await assertMarked('''
class Base {
  Base({this.area});

  final int? area;
}

class Entry extends Base {
  Entry(this.a, [this.b = 0, int c = 0]) : _c = c;

  final int a;
  final int b;
  final int _c;

  int get c => _c;

  Entry [!copyWith!]() => Entry(a);
}

class Child extends Base {
  Child({super.area});

  Child [!copyWith!]() {
    return Child();
  }
}
''');
  }

  Future<void> test_all_passed_derived_or_assigned() async {
    await assertMarked('''
import 'package:flutter/widgets.dart';

class Order {
  Order({required this.id, this.note, bool? wide}) : status = id > 0;

  final int id;
  String? note;
  final bool status;
  bool other = false;

  Order copyWith({int? id}) => Order(id: id ?? this.id, note: note);

  Order other2() => Order(id: id);
}

class Late {
  Late({this.note});

  String? note;

  Late copyWith() => Late()..note = note;
}

class Factory {
  Factory._(this.wide);

  factory Factory({int size = 0}) => Factory._(size > 1);

  final bool wide;

  Factory copyWith() => Factory();
}

class Page extends StatelessWidget {
  const Page({super.key});

  Widget build(BuildContext context) => const SizedBox();

  Page copyWith() => const Page();
}
''');
  }
}
