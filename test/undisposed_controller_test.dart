import 'package:codestyle_lints/src/rules/undisposed_controller.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(UndisposedControllerTest);
  });
}

const _header = '''
import 'package:flutter/widgets.dart';

class Screen extends StatefulWidget {
  State createState() => throw 0;
}

''';

@reflectiveTest
class UndisposedControllerTest extends CodestyleRuleTest {
  @override
  void setUp() {
    rule = UndisposedController();
    super.setUp();
  }

  Future<void> test_notifier_of_the_listen_package() async {
    await assertMarked('''
import 'package:flutter/widgets.dart';
import 'package:listen/listen.dart' as listen;

class Screen extends StatefulWidget {
  State createState() => throw 0;
}

class Notifier extends listen.ChangeNotifier {}

class _S extends State<Screen> {
  final [!notifier!] = Notifier();
}
''');
  }

  Future<void> test_field_never_disposed() async {
    await assertMarked('''
${_header}class _S extends State<Screen> {
  final [!name!] = TextEditingController();
  final [!count!] = ValueNotifier<int>(0);
}
''');
  }

  Future<void> test_created_in_initState() async {
    await assertMarked('''
${_header}class _S extends State<Screen> {
  late final FocusNode [!node!];
  AnimationController? [!animation!];

  void initState() {
    node = FocusNode();
    this.animation = AnimationController();
  }
}
''');
  }

  Future<void> test_listener_removed_only() async {
    await assertMarked('''
${_header}class _S extends State<Screen> {
  final [!name!] = TextEditingController();

  void changed() {}

  void dispose() {
    name.removeListener(changed);
  }
}
''');
  }

  Future<void> test_fallback_of_a_widget_value() async {
    await assertMarked('''
${_header}class _S extends State<Screen> {
  TextEditingController? given;
  late final [!name!] = given ?? TextEditingController();
}
''');
  }

  Future<void> test_disposed_in_every_form() async {
    await assertMarked('''
${_header}class _S extends State<Screen> {
  final a = TextEditingController();
  TextEditingController? b = TextEditingController();
  final c = FocusNode()..addListener(() {});
  final d = FocusNode();
  final e = FocusNode();
  final f = FocusNode();
  final g = FocusNode();

  void disposeLater(Object node) {}

  void initState() {
    disposeLater(e);
  }

  void release(void Function() callback) {}

  void dispose() {
    a.dispose();
    this.b?.dispose();
    c.dispose();
    for (final node in [d]) {
      node.dispose();
    }
    release(f.dispose);
    g..dispose();
  }
}
''');
  }

  Future<void> test_received_or_not_in_a_state() async {
    await assertMarked('''
${_header}class _S extends State<Screen> {
  TextEditingController? given;
  late TextEditingController name;
  static final shared = TextEditingController();

  void initState() {
    name = given!;
  }
}

class Owner {
  final name = TextEditingController();
}
''');
  }
}
