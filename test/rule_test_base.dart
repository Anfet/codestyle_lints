import 'package:analysis_server_plugin/edit/dart/correction_producer.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer_plugin/protocol/protocol_common.dart';
import 'package:analyzer_plugin/utilities/change_builder/change_builder_core.dart';
import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:analyzer_testing/src/analysis_rule/pub_package_resolution.dart' show ExpectedDiagnostic; // ignore: implementation_imports
import 'package:test/test.dart';

/// Rule test with minimal `flutter`, `pdf` and app UI kit stubs.
///
/// The stubs mirror only what the rules inspect: `BuildContext`, `State.context`,
/// an extension getter `kit` on `BuildContext` next to a class with its own `kit`,
/// `Row` and `Column` with the axis arguments and their defaults, and a `Row` and `Column`
/// of another package that have no such arguments. `Navigator`, `NavigatorState`, `showDialog` and its siblings, and the
/// `go_router` package (`GoRouter`, its `BuildContext` extension and `StatefulNavigationShell`) have the navigation
/// methods and state queries that `avoid_router_bypass` tells apart. The `go_router` `GoRoute` with its `builder`,
/// `pageBuilder` and `redirect` arguments and the `extra` getter of `GoRouterState` are what `avoid_unchecked_route_extra`
/// inspects. `require` of `flutter_commons` is the top-level function that throws without an object; `BlocEvent`,
/// `BlocState` and `OnInit` of `flutter_commons` are the Bloc types that `avoid_on_prefixed_event` inspects.
/// `debugPrint` is a top-level function-typed
/// variable of `package:flutter` (`foundation.dart`, re-exported by `material.dart`), and `log_stub`
/// has a `debugPrint` function of its own. `Colors` with its `MaterialColor` and `CupertinoColors` are the palettes that
/// `avoid_raw_color` tells apart; they build on `dart:ui`, so a test that uses them sets `addFlutterPackageDep`.
abstract class CodestyleRuleTest extends AnalysisRuleTest {
  @override
  void setUp() {
    final flutter = newPackage('flutter');
    flutter.addFile('lib/widgets.dart', r'''
class BuildContext {}

class Widget {}

abstract class StatelessWidget extends Widget {
  Widget build(BuildContext context);
}

class Route<T> {}

class MaterialPageRoute<T> extends Route<T> {
  MaterialPageRoute({required Widget Function(BuildContext context) builder});
}

class Navigator {
  static NavigatorState of(BuildContext context, {bool rootNavigator = false}) => NavigatorState();

  static NavigatorState? maybeOf(BuildContext context) => null;

  static bool canPop(BuildContext context) => true;

  static void pop<T extends Object?>(BuildContext context, [T? result]) {}

  static Future<T?> push<T extends Object?>(BuildContext context, Route<T> route) => Future.value();
}

class GlobalKey<T> {
  T? get currentState => null;

  BuildContext? get currentContext => null;
}

class NavigatorState {
  BuildContext get context => BuildContext();

  bool canPop() => true;

  void pop<T extends Object?>([T? result]) {}

  Future<bool> maybePop<T extends Object?>([T? result]) => Future.value(true);

  Future<T?> push<T extends Object?>(Route<T> route) => Future.value();

  void popUntil(bool Function(Route<Object?> route) predicate) {}
}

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
import 'widgets.dart';

export 'colors.dart';
export 'foundation.dart';
export 'painting.dart';

Future<T?> showDialog<T>({required BuildContext context, required Widget Function(BuildContext context) builder}) => Future.value();

Future<T?> showModalBottomSheet<T>({required BuildContext context, required Widget Function(BuildContext context) builder}) =>
    Future.value();

Future<T?> showGeneralDialog<T>({
  required BuildContext context,
  required Widget Function(BuildContext context, Object animation, Object secondaryAnimation) pageBuilder,
}) => Future.value();
''');
    flutter.addFile('lib/colors.dart', r'''
import 'dart:ui';

export 'dart:ui' show Color;

class MaterialColor extends Color {
  const MaterialColor(super.value);

  Color get shade100 => this;
}

abstract final class Colors {
  static const Color transparent = Color(0x00000000);
  static const Color black = Color(0xFF000000);
  static const MaterialColor grey = MaterialColor(0xFF9E9E9E);
  static const MaterialColor red = MaterialColor(0xFFF44336);
}
''');
    flutter.addFile('lib/painting.dart', r'''
class EdgeInsets {
  const EdgeInsets.fromLTRB(double left, double top, double right, double bottom);
  const EdgeInsets.all(double value);
  const EdgeInsets.symmetric({double horizontal = 0.0, double vertical = 0.0});
  const EdgeInsets.only({double left = 0.0, double top = 0.0, double right = 0.0, double bottom = 0.0});
  static const EdgeInsets zero = EdgeInsets.only();
  const EdgeInsets.fromViewPadding(double left, double top, double right, double bottom);
}

class EdgeInsetsDirectional {
  const EdgeInsetsDirectional.fromSTEB(double start, double top, double end, double bottom);
}
''');
    flutter.addFile('lib/cupertino.dart', r'''
import 'dart:ui';

export 'dart:ui' show Color;

abstract final class CupertinoColors {
  static const Color systemGrey = Color(0xFF8E8E93);
}
''');
    newPackage('go_router').addFile('lib/go_router.dart', r'''
import 'package:flutter/widgets.dart';

class GoRouterLocation {
  String get path => '';
}

class GoRouterState {
  GoRouterLocation get uri => GoRouterLocation();

  Object? get extra => null;
}

class GoRoute {
  GoRoute({
    String? path,
    Object? Function(BuildContext context, GoRouterState state)? builder,
    Object? Function(BuildContext context, GoRouterState state)? pageBuilder,
    String? Function(BuildContext context, GoRouterState state)? redirect,
  });
}

class GoRouter {
  static GoRouter of(BuildContext context) => GoRouter();

  static GoRouter? maybeOf(BuildContext context) => null;

  GoRouterState get state => GoRouterState();

  bool canPop() => true;

  void go(String location) {}

  void push(String location) {}

  void pop<T extends Object?>([T? result]) {}
}

extension GoRouterHelper on BuildContext {
  void go(String location) {}

  void goNamed(String name) {}

  void push(String location) {}

  void pop<T extends Object?>([T? result]) {}

  bool canPop() => true;
}

class StatefulNavigationShell {
  void goBranch(int index) {}
}
''');
    newPackage('flutter_commons').addFile('lib/flutter_commons.dart', r'''
T require<T>(T? obj) => obj as T;

abstract class BlocEvent {}

abstract class BlocState {}

class OnInit implements BlocEvent {}

const codestyleRouter = Object();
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

  /// Asserts that [code] reports exactly [diagnostic], applies [producer] at
  /// it and compares the fixed code with [expected].
  Future<void> assertFix(
    String code,
    ExpectedDiagnostic diagnostic,
    ResolvedCorrectionProducer Function(CorrectionProducerContext context) producer,
    String expected,
  ) async {
    final builder = await _computeFix(code, diagnostic, producer);
    final edits = builder.sourceChange.edits.single.edits;
    expect(SourceEdit.applySequence(code, edits), expected);
  }

  /// Asserts that [code] reports exactly [diagnostic] and that [producer] offers no change at it.
  Future<void> assertNoFix(
    String code,
    ExpectedDiagnostic diagnostic,
    ResolvedCorrectionProducer Function(CorrectionProducerContext context) producer,
  ) async {
    final builder = await _computeFix(code, diagnostic, producer);
    expect(builder.sourceChange.edits, isEmpty);
  }

  Future<ChangeBuilder> _computeFix(
    String code,
    ExpectedDiagnostic diagnostic,
    ResolvedCorrectionProducer Function(CorrectionProducerContext context) producer,
  ) async {
    await assertDiagnostics(code, [diagnostic]);
    final reported = result.diagnostics.single;
    final library = await result.session.getResolvedLibrary(result.path) as ResolvedLibraryResult;
    final context = CorrectionProducerContext.createResolved(
      libraryResult: library,
      unitResult: result,
      diagnostic: reported,
      selectionOffset: reported.offset,
      selectionLength: reported.length,
    );
    final builder = ChangeBuilder(session: result.session, defaultEol: '\n');
    await producer(context).compute(builder);
    return builder;
  }
}
