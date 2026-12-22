import 'package:codestyle_lints/src/rules/avoid_on_prefixed_event.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidOnPrefixedEventTest);
  });
}

const _header = '''
import 'package:flutter_commons/flutter_commons.dart';
''';

@reflectiveTest
class AvoidOnPrefixedEventTest extends CodestyleRuleTest {
  @override
  void setUp() {
    rule = AvoidOnPrefixedEvent();
    newPackage('other_events').addFile('lib/other_events.dart', r'''
abstract class BlocEvent {}
''');
    super.setUp();
  }

  Future<void> test_class_extending_event_parent_reports_name() async {
    const code = '''${_header}
abstract class ShopListEvents implements BlocEvent {}

class OnShopTapped extends ShopListEvents {}
''';
    await assertDiagnostics(code, [lint(code.indexOf('OnShopTapped'), 'OnShopTapped'.length)]);
  }

  Future<void> test_final_class_implementing_event_parent_reports_name() async {
    const code = '''${_header}
abstract class WithdrawEvents implements BlocEvent {}

final class OnAmountChanged implements WithdrawEvents {}
''';
    await assertDiagnostics(code, [lint(code.indexOf('OnAmountChanged'), 'OnAmountChanged'.length)]);
  }

  Future<void> test_local_on_init_reports_name() async {
    const code = '''${_header}
class OnInit implements BlocEvent {}
''';
    await assertDiagnostics(code, [lint(code.indexOf('OnInit'), 'OnInit'.length)]);
  }

  Future<void> test_on_prefixed_event_implementing_bloc_event_directly_reports_name() async {
    const code = '''${_header}
class OnSaved implements BlocEvent {}
''';
    await assertDiagnostics(code, [lint(code.indexOf('OnSaved'), 'OnSaved'.length)]);
  }

  Future<void> test_action_name_is_not_reported() async {
    await assertNoDiagnostics('''${_header}
abstract class ShopListEvents implements BlocEvent {}

class ShopTapped extends ShopListEvents {}
''');
  }

  Future<void> test_name_starting_with_online_is_not_reported() async {
    await assertNoDiagnostics('''${_header}
abstract class ShopListEvents implements BlocEvent {}

class OnlineStatusChanged extends ShopListEvents {}
''');
  }

  Future<void> test_name_starting_with_once_is_not_reported() async {
    await assertNoDiagnostics('''${_header}
abstract class ShopListEvents implements BlocEvent {}

class Once extends ShopListEvents {}
''');
  }

  Future<void> test_on_prefix_without_bloc_event_is_not_reported() async {
    await assertNoDiagnostics('''${_header}
class OnboardingState implements BlocState {}

class OnTapHandler {}
''');
  }

  Future<void> test_bloc_event_of_another_package_is_not_reported() async {
    await assertNoDiagnostics('''import 'package:other_events/other_events.dart';

class OnSaved implements BlocEvent {}
''');
  }
}
