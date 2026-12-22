import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer_testing/src/analysis_rule/pub_package_resolution.dart' show ExpectedDiagnostic; // ignore: implementation_imports
import 'package:analyzer_testing/utilities/utilities.dart' show analysisOptionsContent;
import 'package:codestyle_lints/src/rules/duplicate_widget_key.dart';
import 'package:codestyle_lints/src/rules/icon_button_without_tooltip.dart';
import 'package:codestyle_lints/src/rules/index_widget_key.dart';
import 'package:codestyle_lints/src/rules/missing_widget_key.dart';
import 'package:codestyle_lints/src/rules/widget_key_format.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(MissingWidgetKeyTest);
    defineReflectiveTests(WidgetKeyFormatTest);
    defineReflectiveTests(IndexWidgetKeyTest);
    defineReflectiveTests(IconButtonWithoutTooltipTest);
    defineReflectiveTests(DuplicateWidgetKeyTest);
  });
}

const _header = '''
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';

typedef ScreenBuilder = Widget Function(BuildContext context);

void buy() {}

class Plan {
  String get id => '';
}

''';

/// A test of one UI handle advice: the rule is enabled through `codestyle_lints: enable:`, and [sample] is code that the
/// rule reports once at [sampleFragment], used by the shared checks of the enable key and of generated code.
abstract class _UiHandleRuleTest extends CodestyleRuleTest {
  AnalysisRule createRule();

  String get sample;

  String get sampleFragment;

  @override
  void setUp() {
    rule = createRule();
    newPackage('material_ui').addFile('lib/material_ui.dart', r'''
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

class ElevatedButton extends Widget {
  ElevatedButton({Key? key, required void Function()? onPressed, required Widget? child});
}

class IconButton extends Widget {
  IconButton({Key? key, required void Function()? onPressed, required Widget icon, String? tooltip});
}
''');
    super.setUp();
    writeSettings('');
  }

  /// Replaces the options of the test package: the rule is enabled, and [settings] is the rest of the section.
  void writeSettings(String settings) {
    newFile(analysisOptionsPath, '${analysisOptionsContent(rules: [rule.name])}codestyle_lints:\n  enable: [${rule.name}]\n$settings');
  }

  /// Offset of the [sampleFragment] that the rule reports in [source].
  int sampleOffset(String source) => source.indexOf(sampleFragment, _header.length);

  /// Asserts that [code] reports exactly the [fragments], each found after the previous one.
  Future<void> assertReported(String code, List<String> fragments, {String? messageContains}) {
    final source = '$_header$code';
    var next = _header.length;
    final expected = <ExpectedDiagnostic>[];
    for (final fragment in fragments) {
      final offset = source.indexOf(fragment, next);
      expected.add(lint(offset, fragment.length, messageContainsAll: [?messageContains]));
      next = offset + 1;
    }
    return assertDiagnostics(source, expected);
  }

  Future<void> assertNotReported(String code) => assertNoDiagnostics('$_header$code');

  Future<void> test_sample_is_reported() async {
    final source = '$_header$sample';
    await assertDiagnostics(source, [lint(sampleOffset(source), sampleFragment.length)]);
  }

  Future<void> test_without_enable_key_is_not_reported() async {
    newFile(analysisOptionsPath, analysisOptionsContent(rules: [rule.name]));
    await assertNotReported(sample);
  }

  Future<void> test_generated_file_is_not_reported() async {
    final path = '$testPackageLibPath/screen.g.dart';
    newFile(path, '$_header$sample');
    await assertNoDiagnosticsInFile(path);
  }

  Future<void> test_file_with_generated_header_is_not_reported() async {
    await assertNoDiagnostics('// GENERATED CODE - DO NOT MODIFY BY HAND\n$_header$sample');
  }
}

@reflectiveTest
class MissingWidgetKeyTest extends _UiHandleRuleTest {
  @override
  AnalysisRule createRule() => MissingWidgetKey();

  @override
  String get sample => "final button = ElevatedButton(onPressed: buy, child: Text('Buy'));\n";

  @override
  String get sampleFragment => 'ElevatedButton';

  Future<void> test_button_without_key_is_reported_on_the_class_name_with_its_name() async {
    await assertReported(sample, ['ElevatedButton'], messageContains: "'ElevatedButton'");
  }

  Future<void> test_named_constructor_is_reported_on_the_class_name() async {
    await assertReported("final button = ElevatedButton.icon(onPressed: buy, icon: Icon(Icons.close), label: Text('Buy'));\n", [
      'ElevatedButton',
    ]);
  }

  Future<void> test_each_control_of_the_list_is_reported() async {
    await assertReported(
      '''
final controls = [
  FilledButton(onPressed: buy, child: null),
  OutlinedButton(onPressed: buy, child: null),
  TextButton(onPressed: buy, child: null),
  IconButton(onPressed: buy, icon: Icon(Icons.close), tooltip: 'Close'),
  FloatingActionButton.extended(onPressed: buy, label: Text('Add')),
  TextField(),
  TextFormField(),
  Checkbox(value: true, onChanged: null),
  Switch(value: true, onChanged: null),
  Radio<int>(value: 1),
  ListTile(onTap: buy),
  InkWell(onLongPress: buy),
  GestureDetector(onTap: buy),
];
''',
      [
        'FilledButton',
        'OutlinedButton',
        'TextButton',
        'IconButton',
        'FloatingActionButton',
        'TextField',
        'TextFormField',
        'Checkbox',
        'Switch',
        'Radio',
        'ListTile',
        'InkWell',
        'GestureDetector',
      ],
    );
  }

  Future<void> test_project_widget_of_ui_handles_is_reported() async {
    writeSettings('  ui_handles:\n    widgets: [AppButton]\n');
    const code = '''
class AppButton extends Widget {
  AppButton({Key? key, required void Function() onPressed});
}

final button = AppButton(onPressed: buy);
''';
    final source = '$_header$code';
    await assertDiagnostics(source, [
      lint(source.lastIndexOf('AppButton'), 'AppButton'.length, messageContainsAll: ["'AppButton'"]),
    ]);
  }

  Future<void> test_project_widget_without_ui_handles_is_not_reported() async {
    await assertNotReported('''
class AppButton extends Widget {
  AppButton({Key? key, required void Function() onPressed});
}

final button = AppButton(onPressed: buy);
''');
  }

  Future<void> test_control_with_key_is_not_reported() async {
    await assertNotReported("final button = ElevatedButton(key: const ValueKey('plans_buy'), onPressed: buy, child: Text('Buy'));\n");
  }

  Future<void> test_gesture_detector_without_tap_is_not_reported() async {
    await assertNotReported('final detector = GestureDetector(onPanUpdate: (details) {}, child: Text(""));\n');
  }

  Future<void> test_list_tile_and_ink_well_without_tap_are_not_reported() async {
    await assertNotReported('final items = [ListTile(title: Text("Plan")), InkWell(child: Text("Plan"))];\n');
  }

  Future<void> test_control_inside_a_listed_project_widget_is_not_reported() async {
    writeSettings('  ui_handles:\n    widgets: [AppButton]\n');
    await assertNotReported('''
class AppButton extends StatelessWidget {
  AppButton({Key? key, required this.onPressed});

  final void Function() onPressed;

  @override
  Widget build(BuildContext context) => ElevatedButton(onPressed: onPressed, child: Text('Buy'));
}
''');
  }

  Future<void> test_control_inside_an_unlisted_class_is_reported() async {
    await assertReported(
      '''
class AppButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ElevatedButton(onPressed: buy, child: Text('Buy'));
}
''',
      ['ElevatedButton'],
    );
  }

  Future<void> test_control_of_material_ui_is_reported() async {
    const code = '''
import 'package:material_ui/material_ui.dart';

void buy() {}

final button = ElevatedButton(onPressed: buy, child: null);
''';
    await assertDiagnostics(code, [lint(code.indexOf('ElevatedButton'), 'ElevatedButton'.length)]);
  }

  Future<void> test_project_class_named_like_a_control_is_not_reported() async {
    await assertNoDiagnostics('''
class ElevatedButton {
  ElevatedButton({required void Function() onPressed});
}

void buy() {}

final button = ElevatedButton(onPressed: buy);
''');
  }
}

@reflectiveTest
class WidgetKeyFormatTest extends _UiHandleRuleTest {
  @override
  AnalysisRule createRule() => WidgetKeyFormat();

  @override
  String get sample => "const key = ValueKey('BuyButton');\n";

  @override
  String get sampleFragment => "'BuyButton'";

  Future<void> test_literal_that_is_not_snake_case_of_two_words_is_reported_on_the_literal() async {
    await assertReported("final keys = [ValueKey('BuyButton'), ValueKey('buy'), Key('plans-buy'), ValueKey<String>('Plans_buy')];\n", [
      "'BuyButton'",
      "'buy'",
      "'plans-buy'",
      "'Plans_buy'",
    ]);
  }

  Future<void> test_snake_case_literal_and_prefix_ending_with_underscore_are_not_reported() async {
    await assertNotReported(r'''
final plan = Plan();
final keys = [ValueKey('plans_buy'), Key('plans_buy_button'), ValueKey<String>('plan_tile_${plan.id}'), ValueKey('plan_tile_$plan')];
''');
  }

  Future<void> test_interpolation_without_underscore_before_it_is_reported() async {
    await assertReported(
      r'''
final plan = Plan();
final key = ValueKey('tile${plan.id}');
''',
      [r"'tile${plan.id}'"],
    );
  }

  Future<void> test_key_from_a_constant_or_starting_with_an_interpolation_is_not_reported() async {
    await assertNotReported(r'''
const buyKey = 'BuyButton';
final plan = Plan();
final keys = [ValueKey(buyKey), ValueKey('${plan.id}_tile'), ValueKey(1), ObjectKey('Buy')];
''');
  }
}

@reflectiveTest
class IndexWidgetKeyTest extends _UiHandleRuleTest {
  @override
  AnalysisRule createRule() => IndexWidgetKey();

  @override
  String get sample => 'final list = ListView.builder(itemBuilder: (context, i) => Text("", key: ValueKey(i)));\n';

  @override
  String get sampleFragment => 'ValueKey(i)';

  Future<void> test_key_from_the_index_is_reported_on_the_key_expression() async {
    await assertReported(
      r'''
final list = ListView.builder(itemBuilder: (context, i) => Text('', key: ValueKey('row_$i')));
''',
      [r"ValueKey('row_$i')"],
    );
  }

  Future<void> test_index_of_each_builder_is_found() async {
    await assertReported(
      r'''
final separated = ListView.separated(
  itemCount: 2,
  itemBuilder: (context, index) => Text('', key: Key('row_$index')),
  separatorBuilder: (context, index) => Text('', key: ObjectKey(index)),
);
final grid = GridView.builder(itemBuilder: (context, index) => Text('', key: ValueKey(index + 1)));
final page = PageView.builder(itemBuilder: (context, index) => Text('', key: ValueKey(index)));
final sliver = SliverChildBuilderDelegate((context, index) {
  return Text('', key: ValueKey('page_${index}'));
});
''',
      [r"Key('row_$index')", 'ObjectKey(index)', 'ValueKey(index + 1)', 'ValueKey(index)', r"ValueKey('page_${index}')"],
    );
  }

  Future<void> test_key_from_the_item_selected_by_the_index_is_not_reported() async {
    await assertNotReported(r'''
final plans = [Plan()];
final list = ListView.builder(
  itemBuilder: (context, i) => Text('', key: ValueKey('row_${plans[i].id}')),
);
''');
  }

  Future<void> test_int_parameter_of_another_function_is_not_reported() async {
    await assertNotReported(r'''
Widget row(BuildContext context, int i) => Text('', key: ValueKey('row_$i'));
''');
  }
}

@reflectiveTest
class IconButtonWithoutTooltipTest extends _UiHandleRuleTest {
  @override
  AnalysisRule createRule() => IconButtonWithoutTooltip();

  @override
  String get sample => 'final button = IconButton(icon: Icon(Icons.close), onPressed: buy);\n';

  @override
  String get sampleFragment => 'IconButton';

  Future<void> test_each_constructor_without_tooltip_is_reported() async {
    await assertReported('final button = IconButton.filled(icon: Icon(Icons.close), onPressed: buy);\n', ['IconButton']);
  }

  Future<void> test_icon_button_with_tooltip_is_not_reported() async {
    await assertNotReported("final button = IconButton(tooltip: 'Close', icon: Icon(Icons.close), onPressed: buy);\n");
  }

  Future<void> test_icon_button_of_material_ui_is_reported() async {
    const code = '''
import 'package:flutter/material.dart' show Icon, Icons;
import 'package:material_ui/material_ui.dart';

final button = IconButton(icon: Icon(Icons.close), onPressed: null);
''';
    await assertDiagnostics(code, [lint(code.indexOf('IconButton('), 'IconButton'.length)]);
  }

  Future<void> test_icon_button_labeled_by_tooltip_or_semantics_parent_is_not_reported() async {
    await assertNotReported('''
final buttons = [
  Tooltip(message: 'Close', child: IconButton(icon: Icon(Icons.close), onPressed: buy)),
  Semantics(label: 'Close', child: IconButton(icon: Icon(Icons.close), onPressed: buy)),
];
''');
  }

  Future<void> test_icon_button_in_semantics_without_label_is_reported() async {
    await assertReported('final button = Semantics(button: true, child: IconButton(icon: Icon(Icons.close), onPressed: buy));\n', ['IconButton']);
  }

  Future<void> test_other_icon_controls_are_not_reported() async {
    await assertNotReported('final button = FloatingActionButton(onPressed: buy, child: Icon(Icons.close));\n');
  }
}

@reflectiveTest
class DuplicateWidgetKeyTest extends _UiHandleRuleTest {
  @override
  AnalysisRule createRule() => DuplicateWidgetKey();

  @override
  String get sample => "final keys = [ValueKey('plans_buy'), ValueKey('plans_buy')];\n";

  @override
  String get sampleFragment => "'plans_buy'";

  @override
  int sampleOffset(String source) => source.lastIndexOf(sampleFragment);

  Future<void> test_second_and_following_literals_are_reported_with_the_key() async {
    const literal = "'plans_buy'";
    final source = "${_header}final keys = [ValueKey('plans_buy'), Key('plans_buy'), const ValueKey<String>('plans_buy')];\n";
    final first = source.indexOf(literal);
    final second = source.indexOf(literal, first + 1);
    final third = source.indexOf(literal, second + 1);
    await assertDiagnostics(source, [
      lint(second, literal.length, messageContainsAll: [literal]),
      lint(third, literal.length, messageContainsAll: [literal]),
    ]);
  }

  Future<void> test_different_and_interpolated_keys_are_not_reported() async {
    await assertNotReported(r'''
final plan = Plan();
final keys = [ValueKey('plans_buy'), ValueKey('plans_close'), ValueKey('plan_tile_${plan.id}'), ValueKey('plan_tile_${plan.id}')];
''');
  }
}
