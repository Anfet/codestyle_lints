import 'package:analyzer_testing/utilities/utilities.dart' show analysisOptionsContent;
import 'package:codestyle_lints/src/rules/avoid_router_bypass.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidRouterBypassTest);
  });
}

const _hint = 'Use router.pop() or a method of AppRouter (lib/routing/app_router.dart).';
const _section =
    '''
codestyle_lints:
  avoid_router_bypass:
    allow:
      - lib/routing/**
      - lib/ui/config/**
      - lib/**/mock/**
    hint: $_hint
''';
const _dialogSection = '''
codestyle_lints:
  avoid_router_bypass:
    allow_in_dialog_builder: true
    hint: Use router.pop().
''';
const _file = 'lib/ui/billing/billing_screen.dart';
const _imports = '''
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
''';
const _materialUiImports = '''
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart';
''';
const _cupertinoUiImports = '''
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/widgets.dart';
''';

@reflectiveTest
class AvoidRouterBypassTest extends CodestyleRuleTest {
  @override
  void setUp() {
    rule = AvoidRouterBypass();
    newPackage('material_ui').addFile('lib/material_ui.dart', r'''
import 'package:flutter/widgets.dart';

export 'package:flutter/widgets.dart' show BuildContext, Widget;

Future<T?> showDialog<T>({required BuildContext context, required Widget Function(BuildContext context) builder}) => Future.value();
''');
    newPackage('cupertino_ui').addFile('lib/cupertino_ui.dart', r'''
import 'package:flutter/widgets.dart';

export 'package:flutter/widgets.dart' show BuildContext, Widget;

Future<T?> showCupertinoDialog<T>({required BuildContext context, required Widget Function(BuildContext context) builder}) =>
    Future.value();
''');
    super.setUp();
  }

  /// Replaces the options of the test package: the rule stays enabled and [settings] is the project's own part.
  void _writeOptions(String settings) {
    newFile(analysisOptionsPath, analysisOptionsContent(rules: [rule.name]) + settings);
  }

  /// Writes [body] after the imports to [path] of the test package and checks the diagnostics of that file.
  ///
  /// Each expectation names a unique snippet of the code and the method name inside it: the diagnostic sits on that
  /// name. The offsets are taken from the stored text: the in-memory file system keeps the line breaks of the platform.
  Future<void> _check(String path, String body, [List<_Expect> expected = const [], String imports = _imports]) async {
    final full = '$testPackageRootPath/$path';
    final file = newFile(full, '$imports$body\n// ignore_for_file: unused_import\n');
    final stored = file.readAsStringSync();
    await assertDiagnosticsInFile(full, [
      for (final item in expected)
        lint(
          stored.indexOf(item.snippet) + item.snippet.indexOf(item.method),
          item.method.length,
          messageContainsAll: ["Don't navigate with '${item.owner}.${item.method}' outside the project router."],
          correctionContains: item.correction,
        ),
    ]);
  }

  Future<void> test_navigator_instance_methods_are_reported_with_the_hint() async {
    _writeOptions(_section);
    const body = '''
void pop(BuildContext context) => Navigator.of(context).pop();

void maybePop(BuildContext context) => Navigator.of(context).maybePop();

void push(BuildContext context, Route<void> route) => Navigator.of(context).push(route);

void popUntil(BuildContext context) => Navigator.of(context).popUntil((route) => true);

void rootPop(BuildContext context) => Navigator.of(context, rootNavigator: true).pop();
''';
    await _check(_file, body, [
      _Expect('Navigator', 'Navigator.of(context).pop()', 'pop', _hint),
      _Expect('Navigator', 'Navigator.of(context).maybePop()', 'maybePop', _hint),
      _Expect('Navigator', 'Navigator.of(context).push(route)', 'push', _hint),
      _Expect('Navigator', 'Navigator.of(context).popUntil(', 'popUntil', _hint),
      _Expect('Navigator', 'rootNavigator: true).pop()', 'pop', _hint),
    ]);
  }

  Future<void> test_navigator_static_methods_are_reported() async {
    _writeOptions(_section);
    const body = '''
void pop(BuildContext context) => Navigator.pop(context, true);

void push(BuildContext context, Route<void> route) => Navigator.push(context, route);
''';
    await _check(_file, body, [
      _Expect('Navigator', 'Navigator.pop(context, true)', 'pop', _hint),
      _Expect('Navigator', 'Navigator.push(context, route)', 'push', _hint),
    ]);
  }

  Future<void> test_go_router_calls_are_reported_with_their_owner() async {
    _writeOptions(_section);
    const body = '''
void goOf(BuildContext context) => GoRouter.of(context).go('/x');

void goContext(BuildContext context) => context.go('/x');

void pushContext(BuildContext context) => context.push('/x');

void popContext(BuildContext context) => context.pop();

void goNamed(BuildContext context) => context.goNamed('x');
''';
    await _check(_file, body, [
      _Expect('GoRouter', "GoRouter.of(context).go('/x')", 'go', _hint),
      _Expect('BuildContext', "context.go('/x')", 'go', _hint),
      _Expect('BuildContext', "context.push('/x')", 'push', _hint),
      _Expect('BuildContext', 'context.pop()', 'pop', _hint),
      _Expect('BuildContext', "context.goNamed('x')", 'goNamed', _hint),
    ]);
  }

  Future<void> test_go_router_navigation_is_reported_and_its_state_read_is_not() async {
    _writeOptions(_section);
    const body = '''
String path(BuildContext context) => GoRouter.of(context).state.uri.path;

void go(BuildContext context) => GoRouter.of(context).go('/x');
''';
    await _check(_file, body, [_Expect('GoRouter', "GoRouter.of(context).go('/x')", 'go', _hint)]);
  }

  Future<void> test_state_queries_are_not_reported() async {
    _writeOptions(_section);
    const body = '''
Object? maybe(BuildContext context) => GoRouter.maybeOf(context);

bool canPop(BuildContext context) => Navigator.of(context).canPop();

bool canPopStatic(BuildContext context) => Navigator.canPop(context);

bool canPopContext(BuildContext context) => context.canPop();

Object? maybeNavigator(BuildContext context) => Navigator.maybeOf(context);
''';
    await _check(_file, body);
  }

  Future<void> test_navigator_pop_is_reported_and_the_pop_of_a_project_class_is_not() async {
    _writeOptions(_section);
    const body = '''
class AppRouter {
  void pop() {}

  void push(String name) {}

  void goHome() {}
}

final router = AppRouter();

void close() => router.pop();

void open() => router.push('x');

void home() => router.goHome();

void closeNavigator(BuildContext context) => Navigator.of(context).pop();
''';
    await _check(_file, body, [_Expect('Navigator', 'Navigator.of(context).pop();', 'pop', _hint)]);
  }

  Future<void> test_branch_switch_and_a_route_that_is_not_pushed_are_not_reported() async {
    _writeOptions(_section);
    const body = '''
void branch(StatefulNavigationShell shell) => shell.goBranch(1);

Route<void> route() => MaterialPageRoute<void>(builder: (context) => Widget());
''';
    await _check(_file, body);
  }

  Future<void> test_call_in_a_dialog_builder_is_not_reported_when_the_flag_is_true() async {
    _writeOptions(_dialogSection);
    const body = '''
void open(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (dialogContext) => Builder(onTap: () {
      void close() => Navigator.of(dialogContext).pop();
      close();
    }),
  );
}

class Builder extends Widget {
  Builder({required void Function() onTap});
}
''';
    await _check(_file, body);
  }

  Future<void> test_same_pop_in_a_widget_build_is_reported_when_the_flag_is_true() async {
    _writeOptions(_dialogSection);
    const body = '''
class GoLiveDialog extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    Navigator.of(context).pop();
    return Widget();
  }
}
''';
    await _check(_file, body, [_Expect('Navigator', 'Navigator.of(context).pop()', 'pop', 'Use router.pop().')]);
  }

  Future<void> _checkPopInDialogBuilder(String settings) async {
    _writeOptions('codestyle_lints:\n  avoid_router_bypass:\n    $settings\n');
    const body = '''
void open(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (dialogContext) {
      Navigator.of(dialogContext).pop();
      return Widget();
    },
  );
}
''';
    await _check(_file, body, [_Expect('Navigator', 'Navigator.of(dialogContext).pop()', 'pop', null)]);
  }

  Future<void> test_same_pop_in_a_dialog_builder_is_reported_when_the_flag_is_false() => _checkPopInDialogBuilder('allow_in_dialog_builder: false');

  Future<void> test_dialog_builder_of_material_ui_is_skipped_when_the_flag_is_true() async {
    _writeOptions(_dialogSection);
    const body = '''
void open(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (dialogContext) {
      Navigator.of(dialogContext).pop();
      return Widget();
    },
  );
}
''';
    await _check(_file, body, [], _materialUiImports);
  }

  Future<void> test_dialog_builder_of_material_ui_is_reported_when_the_flag_is_false() async {
    _writeOptions('codestyle_lints:\n  avoid_router_bypass:\n    allow_in_dialog_builder: false\n');
    const body = '''
void open(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (dialogContext) {
      Navigator.of(dialogContext).pop();
      return Widget();
    },
  );
}
''';
    await _check(_file, body, [_Expect('Navigator', 'Navigator.of(dialogContext).pop()', 'pop', null)], _materialUiImports);
  }

  Future<void> test_dialog_builder_of_cupertino_ui_is_skipped_when_the_flag_is_true() async {
    _writeOptions(_dialogSection);
    const body = '''
void open(BuildContext context) {
  showCupertinoDialog<void>(
    context: context,
    builder: (dialogContext) {
      Navigator.of(dialogContext).pop();
      return Widget();
    },
  );
}
''';
    await _check(_file, body, [], _cupertinoUiImports);
  }

  Future<void> test_same_pop_in_a_dialog_builder_is_reported_when_the_flag_is_missing() => _checkPopInDialogBuilder('hint: Use router.pop().');

  Future<void> test_other_modal_functions_and_their_builder_arguments_are_recognized() async {
    _writeOptions(_dialogSection);
    const body = '''
void sheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    builder: (sheetContext) {
      Navigator.pop(sheetContext);
      return Widget();
    },
  );
}

void general(BuildContext context) {
  showGeneralDialog<void>(
    context: context,
    pageBuilder: (pageContext, animation, secondary) {
      Navigator.pop(pageContext);
      return Widget();
    },
  );
}
''';
    await _check(_file, body);
  }

  Future<void> test_a_closure_that_is_not_the_builder_and_a_project_function_are_not_a_dialog_builder() async {
    _writeOptions(_dialogSection);
    const body = '''
Future<T?> pickUser<T>({required BuildContext context, required Widget Function(BuildContext context) builder}) => Future.value();

void project(BuildContext context) {
  pickUser<void>(
    context: context,
    builder: (pickContext) {
      Navigator.pop(pickContext);
      return Widget();
    },
  );
}

void other(BuildContext context) {
  showGeneralDialog<void>(
    context: context,
    pageBuilder: (pageContext, animation, secondary) => Widget(),
  );
  Navigator.pop(context);
}
''';
    await _check(_file, body, [
      _Expect('Navigator', 'Navigator.pop(pickContext)', 'pop', 'Use router.pop().'),
      _Expect('Navigator', 'Navigator.pop(context);', 'pop', 'Use router.pop().'),
    ]);
  }

  Future<void> test_a_project_function_named_show_dialog_is_not_a_dialog_builder() async {
    _writeOptions(_dialogSection);
    const body = '''
Future<T?> showDialog<T>({required BuildContext context, required Widget Function(BuildContext context) builder}) => Future.value();

void project(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (dialogContext) {
      Navigator.pop(dialogContext);
      return Widget();
    },
  );
}
''';
    await _check(_file, body, [_Expect('Navigator', 'Navigator.pop(dialogContext)', 'pop', 'Use router.pop().')]);
  }

  Future<void> test_a_file_under_allow_is_not_checked() async {
    _writeOptions(_section);
    const body = 'void pop(BuildContext context) => Navigator.of(context).pop();\n';
    for (final path in ['lib/routing/app_router.dart', 'lib/routing/nested/deep/impl.dart', 'lib/ui/config/config_screen.dart']) {
      await _check(path, body);
    }
  }

  Future<void> test_double_star_matches_any_depth_including_none() async {
    _writeOptions(_section);
    const body = 'void pop(BuildContext context) => Navigator.of(context).pop();\n';
    // `lib/**/mock/**` matches the folder directly under `lib` and a deep one.
    await _check('lib/mock/sheet.dart', body);
    await _check('lib/data/push/mock/push_mock_sheet.dart', body);
  }

  Future<void> test_star_stays_inside_one_segment() async {
    _writeOptions('''
codestyle_lints:
  avoid_router_bypass:
    allow: [lib/ui/*_sheet.dart]
''');
    const body = 'void pop(BuildContext context) => Navigator.of(context).pop();\n';
    await _check('lib/ui/billing_sheet.dart', body);
    await _check(
      'lib/ui/billing/billing_sheet.dart',
      body,
      [_Expect('Navigator', 'Navigator.of(context).pop()', 'pop', null)],
    );
  }

  Future<void> test_a_file_outside_every_allow_pattern_is_reported() async {
    _writeOptions(_section);
    const body = 'void pop(BuildContext context) => Navigator.of(context).pop();\n';
    for (final path in ['lib/ui/billing/billing_screen.dart', 'lib/routing_extra/x.dart', 'test/mock/x.dart']) {
      await _check(path, body, [_Expect('Navigator', 'Navigator.of(context).pop()', 'pop', _hint)]);
    }
  }

  Future<void> test_without_a_hint_the_correction_is_the_default_text() async {
    _writeOptions('codestyle_lints:\n  avoid_router_bypass:\n    allow: [lib/routing/**]\n');
    const body = 'void pop(BuildContext context) => Navigator.of(context).pop();\n';
    await _check(_file, body, [_Expect('Navigator', 'Navigator.of(context).pop()', 'pop', 'Navigate through the project router.')]);
  }

  Future<void> test_an_empty_section_enables_the_rule_with_default_text() async {
    _writeOptions('codestyle_lints:\n  avoid_router_bypass:\n');
    const body = 'void pop(BuildContext context) => Navigator.of(context).pop();\n';
    await _check(_file, body, [_Expect('Navigator', 'Navigator.of(context).pop()', 'pop', 'Navigate through the project router.')]);
  }

  Future<void> test_fields_of_the_wrong_type_are_ignored_and_the_plugin_keeps_working() async {
    _writeOptions('''
codestyle_lints:
  avoid_router_bypass:
    allow: lib/ui/**
    allow_in_dialog_builder: "yes"
    hint: [not, a, string]
''');
    const body = '''
void pop(BuildContext context) => Navigator.of(context).pop();

void open(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (dialogContext) {
      Navigator.pop(dialogContext);
      return Widget();
    },
  );
}
''';
    const text = 'Navigate through the project router.';
    await _check(_file, body, [
      _Expect('Navigator', 'Navigator.of(context).pop()', 'pop', text),
      _Expect('Navigator', 'Navigator.pop(dialogContext)', 'pop', text),
    ]);
  }

  Future<void> test_a_list_with_a_non_string_item_is_ignored_as_a_whole() async {
    _writeOptions('codestyle_lints:\n  avoid_router_bypass:\n    allow: [lib/ui/**, 42]\n');
    const body = 'void pop(BuildContext context) => Navigator.of(context).pop();\n';
    await _check(_file, body, [_Expect('Navigator', 'Navigator.of(context).pop()', 'pop', null)]);
  }

  Future<void> test_without_the_section_reports_with_the_default_correction() async {
    _writeOptions('');
    const body = 'void pop(BuildContext context) => Navigator.of(context).pop();\n';
    await _check(_file, body, [_Expect('Navigator', 'Navigator.of(context).pop()', 'pop', 'Navigate through the project router.')]);
  }

  Future<void> test_a_section_of_other_rules_leaves_the_rule_on_with_the_defaults() async {
    _writeOptions('codestyle_lints:\n  disable: []\n');
    const body = 'void pop(BuildContext context) => Navigator.of(context).pop();\n';
    await _check(_file, body, [_Expect('Navigator', 'Navigator.of(context).pop()', 'pop', 'Navigate through the project router.')]);
  }

  Future<void> test_a_section_that_is_a_bool_reads_as_no_section() async {
    _writeOptions('codestyle_lints:\n  avoid_router_bypass: true\n');
    const body = 'void pop(BuildContext context) => Navigator.of(context).pop();\n';
    await _check(_file, body, [_Expect('Navigator', 'Navigator.of(context).pop()', 'pop', 'Navigate through the project router.')]);
  }

  Future<void> test_a_section_that_is_a_list_reads_as_no_section() async {
    _writeOptions('codestyle_lints:\n  avoid_router_bypass: [a]\n');
    const body = 'void pop(BuildContext context) => Navigator.of(context).pop();\n';
    await _check(_file, body, [_Expect('Navigator', 'Navigator.of(context).pop()', 'pop', 'Navigate through the project router.')]);
  }

  Future<void> test_without_the_section_the_router_file_of_the_project_is_reported() async {
    _writeOptions('');
    const body = 'void pop(BuildContext context) => Navigator.of(context).pop();\n';
    await _check('lib/routing/app_router.dart', body, [_Expect('Navigator', 'Navigator.of(context).pop()', 'pop', null)]);
  }

  Future<void> test_without_the_section_a_dialog_builder_call_is_reported() async {
    _writeOptions('');
    const body = '''
void open(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (dialogContext) {
      Navigator.pop(dialogContext);
      return Widget();
    },
  );
}
''';
    await _check(_file, body, [_Expect('Navigator', 'Navigator.pop(dialogContext)', 'pop', null)]);
  }

  Future<void> test_a_global_navigator_key_is_reported_when_it_navigates() async {
    _writeOptions('');
    const body = '''
final key = GlobalKey<NavigatorState>();

void pop() => key.currentState!.pop();

void push(Route<void> route) => key.currentState?.push(route);

void goPath() => key.currentContext!.go('/x');
''';
    await _check(_file, body, [
      _Expect('Navigator', 'key.currentState!.pop()', 'pop', null),
      _Expect('Navigator', 'key.currentState?.push(route)', 'push', null),
      _Expect('BuildContext', "key.currentContext!.go('/x')", 'go', null),
    ]);
  }

  Future<void> test_a_global_navigator_key_without_navigation_is_not_reported() async {
    _writeOptions('');
    const body = '''
final key = GlobalKey<NavigatorState>();

BuildContext? stateContext() => key.currentState!.context;

BuildContext? keyContext() => key.currentContext;
''';
    await _check(_file, body);
  }

  Future<void> test_annotated_class_calls_are_not_reported() async {
    _writeOptions('');
    const body = '''
const codestyleRouter = Object();

@codestyleRouter
class AppRouter {
  AppRouter(this.context) {
    Navigator.of(context).pop();
  }

  final BuildContext context;

  void close(BuildContext context) => Navigator.of(context).pop();

  void open(BuildContext context) => context.go('/x');

  void read(BuildContext context) => GoRouter.of(context).go('/x');

  void later(BuildContext context) {
    void inner() => Navigator.pop(context, true);
    inner();
  }
}
''';
    await _check(_file, body);
  }

  Future<void> test_annotated_class_with_the_prefixed_annotation_is_not_reported() async {
    _writeOptions('');
    const body = '''
import 'package:flutter_commons/flutter_commons.dart' as fc;

@fc.codestyleRouter
class AppRouterImpl {
  void close(BuildContext context) => Navigator.of(context).pop();
}
''';
    await _check(_file, body);
  }

  Future<void> test_annotated_class_dialog_builder_is_not_reported_when_the_flag_is_false() async {
    _writeOptions('codestyle_lints:\n  avoid_router_bypass:\n    allow_in_dialog_builder: false\n');
    const body = '''
const codestyleRouter = Object();

@codestyleRouter
class AppRouter {
  void open(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        Navigator.of(dialogContext).pop();
        return Widget();
      },
    );
  }
}

void openTop(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (menuContext) {
      Navigator.of(menuContext).pop();
      return Widget();
    },
  );
}
''';
    await _check(_file, body, [_Expect('Navigator', 'Navigator.of(menuContext).pop()', 'pop', null)]);
  }

  Future<void> test_annotated_class_field_initializer_is_not_reported_and_the_same_closure_in_a_top_level_variable_is() async {
    _writeOptions(_section);
    const body = '''
const codestyleRouter = Object();

@codestyleRouter
class AppRouter {
  final void Function(BuildContext) close = (context) => Navigator.of(context).pop();
}

final void Function(BuildContext) closeTop = (topContext) => Navigator.of(topContext).pop();
''';
    await _check(_file, body, [_Expect('Navigator', 'Navigator.of(topContext).pop()', 'pop', _hint)]);
  }

  Future<void> test_annotated_class_navigator_key_pop_is_not_reported_and_the_same_call_in_a_top_level_function_is() async {
    _writeOptions(_section);
    const body = '''
const codestyleRouter = Object();

@codestyleRouter
class AppRouter {
  final navigatorKey = GlobalKey<NavigatorState>();

  void back() => navigatorKey.currentState!.pop();
}

void backTop(GlobalKey<NavigatorState> topNavigatorKey) => topNavigatorKey.currentState!.pop();
''';
    await _check(_file, body, [_Expect('Navigator', 'topNavigatorKey.currentState!.pop()', 'pop', _hint)]);
  }

  Future<void> test_pop_in_annotated_class_is_not_reported_and_the_same_pop_in_its_subclass_is() async {
    _writeOptions(_section);
    const body = '''
const codestyleRouter = Object();

@codestyleRouter
class AppRouter {
  void close(BuildContext context) => Navigator.of(context).pop(true);
}

class AppRouterImpl extends AppRouter {
  void back(BuildContext context) => Navigator.of(context).pop(false);
}
''';
    await _check(_file, body, [_Expect('Navigator', 'Navigator.of(context).pop(false)', 'pop', _hint)]);
  }

  Future<void> test_pop_in_annotated_class_is_not_reported_and_the_same_pop_in_a_top_level_function_is() async {
    _writeOptions(_section);
    const body = '''
const codestyleRouter = Object();

@codestyleRouter
class AppRouter {
  void close(BuildContext context) => Navigator.of(context).pop();
}

void closeTop(BuildContext context) => Navigator.of(context).maybePop();
''';
    await _check(_file, body, [_Expect('Navigator', 'Navigator.of(context).maybePop()', 'maybePop', _hint)]);
  }

  Future<void> test_pop_in_an_extension_of_the_same_file_is_reported() async {
    _writeOptions(_section);
    const body = '''
const codestyleRouter = Object();

@codestyleRouter
class AppRouter {
  void close(BuildContext context) => Navigator.of(context).pop();
}

extension RouterX on BuildContext {
  void closeHere() => Navigator.of(this).pop();
}
''';
    await _check(_file, body, [_Expect('Navigator', 'Navigator.of(this).pop()', 'pop', _hint)]);
  }

  Future<void> test_other_annotations_do_not_exempt_the_class() async {
    _writeOptions(_section);
    const body = '''
class CodestyleRouter {
  const CodestyleRouter();
}

class Keep {
  const Keep();
}

@CodestyleRouter()
class AppRouter {
  void close(BuildContext context) => Navigator.of(context).pop();
}

@Keep()
class Screen {
  void close(BuildContext context) => Navigator.of(context).maybePop();
}
''';
    await _check(_file, body, [
      _Expect('Navigator', 'Navigator.of(context).pop()', 'pop', _hint),
      _Expect('Navigator', 'Navigator.of(context).maybePop()', 'maybePop', _hint),
    ]);
  }

  Future<void> test_disable_switches_the_rule_off_without_the_section() async {
    _writeOptions('codestyle_lints:\n  disable: [avoid_router_bypass]\n');
    const body = 'void pop(BuildContext context) => Navigator.of(context).pop();\n';
    await _check(_file, body);
  }

  Future<void> test_disable_switches_the_rule_off_even_with_the_section() async {
    _writeOptions('''
codestyle_lints:
  disable: [avoid_router_bypass]
  avoid_router_bypass:
    hint: $_hint
''');
    const body = 'void pop(BuildContext context) => Navigator.of(context).pop();\n';
    await _check(_file, body);
  }
}

class _Expect {
  _Expect(this.owner, this.snippet, this.method, this.correction);

  /// `Navigator`, `GoRouter` or `BuildContext`: the name before the method in the message.
  final String owner;

  /// A unique piece of the code that holds the reported call.
  final String snippet;

  /// The method name that the diagnostic sits on.
  final String method;

  /// The text expected in the correction; `null` when the case does not check it.
  final String? correction;
}
