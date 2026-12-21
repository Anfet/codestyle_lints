import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';

/// Rule test with minimal `flutter`, `pdf` and app UI kit stubs.
///
/// The stubs mirror only what the rules inspect: `BuildContext`, `State.context`,
/// an extension getter `kit` on `BuildContext` next to a class with its own `kit`,
/// `Row` and `Column` with the axis arguments and their defaults, and a `Row` and `Column`
/// of another package that have no such arguments. `debugPrint` is a top-level function-typed
/// variable of `package:flutter` (`foundation.dart`, re-exported by `material.dart`), and `log_stub`
/// has a `debugPrint` function of its own.
abstract class CodestyleRuleTest extends AnalysisRuleTest {
  @override
  void setUp() {
    final flutter = newPackage('flutter');
    flutter.addFile('lib/widgets.dart', r'''
class BuildContext {}

abstract class State<T> {
  BuildContext get context => BuildContext();
}

enum MainAxisSize { min, max }

enum CrossAxisAlignment { start, end, center, stretch, baseline }

class Row {
  const Row({
    MainAxisSize mainAxisSize = MainAxisSize.max,
    CrossAxisAlignment crossAxisAlignment = CrossAxisAlignment.center,
    List<Object> children = const [],
  });

}

class Column {
  const Column({
    MainAxisSize mainAxisSize = MainAxisSize.max,
    CrossAxisAlignment crossAxisAlignment = CrossAxisAlignment.center,
    List<Object> children = const [],
  });
}
''');
    flutter.addFile('lib/foundation.dart', r'''
typedef DebugPrintCallback = void Function(String? message, {int? wrapWidth});

void debugPrintThrottled(String? message, {int? wrapWidth}) {}

DebugPrintCallback debugPrint = debugPrintThrottled;
''');
    flutter.addFile('lib/material.dart', r'''
export 'foundation.dart';
''');
    newPackage('log_stub').addFile('lib/log.dart', r'''
void debugPrint(String message) {}
''');
    newPackage('pdf').addFile('lib/widgets.dart', r'''
class Row {
  const Row({List<Object> children = const []});
}

class Column {
  const Column({List<Object> children = const []});
}
''');
    newPackage('kit_stub').addFile('lib/kit.dart', r'''
import 'package:flutter/widgets.dart';

class UiKit {
  String get textSecondary => '';

  String get signInShowcase => '';
}

extension BuildContextExt on BuildContext {
  UiKit get kit => UiKit();
}

class Controller {
  UiKit get kit => UiKit();
}
''');
    super.setUp();
  }
}
