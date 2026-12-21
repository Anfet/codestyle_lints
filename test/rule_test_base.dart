import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';

/// Rule test with minimal `flutter` and app UI kit stubs.
///
/// The stubs mirror only what the rule inspects: `BuildContext`, `State.context`,
/// and an extension getter `kit` on `BuildContext` next to a class with its own `kit`.
abstract class CodestyleRuleTest extends AnalysisRuleTest {
  @override
  void setUp() {
    newPackage('flutter').addFile('lib/widgets.dart', r'''
class BuildContext {}

abstract class State<T> {
  BuildContext get context => BuildContext();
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
