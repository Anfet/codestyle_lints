import 'package:codestyle_lints/src/rules/specify_row_column_axes.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(SpecifyRowColumnAxesTest);
  });
}

const _header = '''
import 'package:flutter/widgets.dart';
''';

const _pdfImport = "import 'package:pdf/widgets.dart' as pw;\n";

const _bothMessage = "doesn't set 'mainAxisSize' and 'crossAxisAlignment'.";
const _bothCorrection = "Try adding 'mainAxisSize: MainAxisSize.max, crossAxisAlignment: CrossAxisAlignment.center' to keep the current layout.";
const _mainMessage = "doesn't set 'mainAxisSize'.";
const _mainCorrection = "Try adding 'mainAxisSize: MainAxisSize.max' to keep the current layout.";
const _crossMessage = "doesn't set 'crossAxisAlignment'.";
const _crossCorrection = "Try adding 'crossAxisAlignment: CrossAxisAlignment.center' to keep the current layout.";

@reflectiveTest
class SpecifyRowColumnAxesTest extends CodestyleRuleTest {
  @override
  void setUp() {
    rule = SpecifyRowColumnAxes();
    super.setUp();
  }

  /// Expects one diagnostic on the first [name] of [code] that starts with [anchor].
  ///
  /// The class name sits at [offset] inside [anchor]; the message must contain
  /// [message] and the correction must contain [correction].
  _lintAt(String code, String anchor, String name, String message, String correction, {int offset = 0}) {
    return lint(
      code.indexOf(anchor) + offset,
      name.length,
      messageContainsAll: ["'$name' $message"],
      correctionContains: correction,
    );
  }

  // Rows of the Contract table: a Row or Column that does not name an axis argument.

  Future<void> test_column_without_axes_reports_both() async {
    const code = '''${_header}
Object build() => Column(children: []);
''';
    await assertDiagnostics(code, [_lintAt(code, 'Column(children', 'Column', _bothMessage, _bothCorrection)]);
  }

  Future<void> test_row_without_axes_reports_both() async {
    const code = '''${_header}
Object build() => Row(children: []);
''';
    await assertDiagnostics(code, [_lintAt(code, 'Row(children', 'Row', _bothMessage, _bothCorrection)]);
  }

  Future<void> test_const_row_without_axes_reports_both() async {
    const code = '''${_header}
Object build() => const Row(children: []);
''';
    await assertDiagnostics(code, [_lintAt(code, 'Row(children', 'Row', _bothMessage, _bothCorrection)]);
  }

  Future<void> test_column_with_cross_axis_reports_main_axis_only() async {
    const code = '''${_header}
Object build() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: []);
''';
    await assertDiagnostics(code, [_lintAt(code, 'Column(crossAxisAlignment', 'Column', _mainMessage, _mainCorrection)]);
  }

  Future<void> test_row_with_main_axis_reports_cross_axis_only() async {
    const code = '''${_header}
Object build() => Row(mainAxisSize: MainAxisSize.min, children: []);
''';
    await assertDiagnostics(code, [_lintAt(code, 'Row(mainAxisSize', 'Row', _crossMessage, _crossCorrection)]);
  }

  Future<void> test_prefixed_row_reports_on_class_name() async {
    const code = '''
import 'package:flutter/widgets.dart' as widgets;

Object build() => widgets.Row(children: []);
''';
    await assertDiagnostics(code, [
      _lintAt(code, 'widgets.Row(children', 'Row', _bothMessage, _bothCorrection, offset: 'widgets.'.length),
    ]);
  }

  // Rows of the Contract table: a Row or Column that names both arguments is not reported.

  Future<void> test_row_with_both_axes_is_not_reported() async {
    await assertNoDiagnostics('''${_header}
Object build() => Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: []);
''');
  }

  Future<void> test_column_child_row_reports_only_column() async {
    const code = '''${_header}
Object build() => Column(children: [Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [])]);
''';
    await assertDiagnostics(code, [_lintAt(code, 'Column(children', 'Column', _bothMessage, _bothCorrection)]);
  }

  Future<void> test_row_child_without_axes_reports_only_row() async {
    const code = '''${_header}
Object build() => Column(mainAxisSize: MainAxisSize.max, crossAxisAlignment: CrossAxisAlignment.center, children: [Row(children: [])]);
''';
    await assertDiagnostics(code, [_lintAt(code, 'Row(children', 'Row', _bothMessage, _bothCorrection)]);
  }

  // Classes that are not Flutter's Row or Column.

  Future<void> test_other_package_row_and_column_are_not_reported() async {
    await assertNoDiagnostics('''$_pdfImport
Object build() => pw.Column(children: [pw.Row(children: [])]);
''');
  }

  Future<void> test_row_and_column_of_this_library_are_not_reported() async {
    await assertNoDiagnostics('''
class Row {
  const Row({List<Object> children = const []});
}

class Column {
  const Column({List<Object> children = const []});
}

Object build() => const Column(children: [Row(children: [])]);
''');
  }

  Future<void> test_disabled_rule_is_not_reported() async {
    newFile(analysisOptionsPath, '''
codestyle_lints:
  disable:
    - specify_row_column_axes
''');
    await assertNoDiagnostics('''${_header}
Object build() => Column(children: []);
''');
  }
}
