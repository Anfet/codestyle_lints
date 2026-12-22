import 'package:analyzer_testing/utilities/utilities.dart' show analysisOptionsContent;
import 'package:codestyle_lints/src/rules/avoid_unchecked_route_extra.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidUncheckedRouteExtraTest);
  });
}

const _message = "Don't require an object in 'extra' when the route is built.";
const _correction = "Try passing route values in path or query parameters, or check 'extra' with 'is' in the route's redirect.";
const _file = 'lib/routing/app_routes.dart';
const _imports = '''
import 'package:flutter/widgets.dart';
import 'package:flutter_commons/flutter_commons.dart';
import 'package:go_router/go_router.dart';

class VisitModel {}

class Args {}

class Upgrade {}

class M {}

Object view({Object? visit, Object? type, Object? arguments, Object? images, Object? args}) => Object();

Object page(Object child) => child;

Object wrap(Object Function() build) => build();

Object? tryParse(Object? value) => value;
''';

@reflectiveTest
class AvoidUncheckedRouteExtraTest extends CodestyleRuleTest {
  @override
  void setUp() {
    rule = AvoidUncheckedRouteExtra();
    super.setUp();
  }

  /// Writes [body] after the imports and checks that the diagnostics sit on the `extra` of each [reads] snippet.
  ///
  /// A snippet is a unique piece of code that contains `extra`; the diagnostic sits on that name.
  Future<void> _check(String body, [List<String> reads = const []]) async {
    final full = '$testPackageRootPath/$_file';
    final file = newFile(full, '$_imports$body\n// ignore_for_file: unused_import\n');
    final stored = file.readAsStringSync();
    await assertDiagnosticsInFile(full, [
      for (final snippet in reads)
        lint(
          stored.indexOf(snippet) + snippet.indexOf('extra'),
          'extra'.length,
          messageContainsAll: [_message],
          correctionContains: _correction,
        ),
    ]);
  }

  Future<void> test_unchecked_reads_in_a_builder_are_reported() async {
    const body = '''
final first = GoRoute(pageBuilder: (c, s) => page(view(visit: s.extra! as VisitModel)));

final second = GoRoute(builder: (c, s) {
  final args = require(s.extra) as Args;
  return view(args: args);
});

final third = GoRoute(pageBuilder: (c, s) => page(wrap(() => view(images: (s.extra as Iterable).toList()))));

final fourth = GoRoute(builder: (c, s) => view(arguments: s.extra as Args));
''';
    await _check(body, ['s.extra! as VisitModel', 'require(s.extra)', 's.extra as Iterable', 's.extra as Args']);
  }

  Future<void> test_reads_that_do_not_throw_without_the_object_are_not_reported() async {
    const body = '''
final nullable = GoRoute(builder: (c, s) => view(type: s.extra as Upgrade?));

final passedOn = GoRoute(builder: (c, s) => view(arguments: s.extra));

final tested = GoRoute(builder: (c, s) => view(type: s.extra is Upgrade ? 1 : null));

final parsed = GoRoute(builder: (c, s) => view(images: tryParse(s.extra)));

final matched = GoRoute(builder: (c, s) {
  switch (s.extra) {
    case Upgrade():
      return view();
    default:
      return view();
  }
});

typedef Maybe = String?;

final dynamicCast = GoRoute(builder: (c, s) => view(arguments: s.extra as dynamic));

final aliasCast = GoRoute(builder: (c, s) => view(type: s.extra as Maybe));
''';
    await _check(body);
  }

  Future<void> test_reads_outside_a_builder_are_not_reported() async {
    const body = '''
final redirected = GoRoute(path: '/a', redirect: (c, s) {
  final value = s.extra!;
  return value.toString();
});

Object? route(GoRouterState state) => state.extra!;

class Router {
  Object? read(GoRouterState state) => state.extra as Args;
}
''';
    await _check(body);
  }

  Future<void> test_a_read_of_another_extra_is_not_reported() async {
    const body = '''
class Other {
  Object? get extra => null;
}

final other = GoRoute(builder: (c, s) => view(visit: Other().extra! as VisitModel));
''';
    await _check(body);
  }

  Future<void> test_a_redirect_that_tests_extra_with_is_accepts_the_builder_reads() async {
    const body = '''
final checked = GoRoute(
  redirect: (c, s) {
    final data = s.extra;
    return data is M ? null : '/';
  },
  builder: (c, s) => view(visit: s.extra! as VisitModel),
);

final directly = GoRoute(
  redirect: (c, s) => s.extra is M ? null : '/',
  builder: (c, s) => view(args: s.extra as Args),
);
''';
    await _check(body);
  }

  Future<void> test_an_is_test_of_another_extra_in_redirect_does_not_accept_the_read() async {
    const body = '''
class Box {
  Object? get extra => null;
}

final checked = GoRoute(
  redirect: (c, s) => Box().extra is M ? null : '/',
  builder: (c, s) => view(visit: s.extra! as VisitModel),
);

final local = GoRoute(
  redirect: (c, s) {
    final data = Box().extra;
    return data is M ? null : '/';
  },
  builder: (c, s) => view(args: s.extra as Args),
);
''';
    await _check(body, ['s.extra! as VisitModel', 's.extra as Args']);
  }

  Future<void> test_a_redirect_of_another_route_does_not_accept_the_read() async {
    const body = '''
final checked = GoRoute(
  path: '/checked',
  redirect: (c, s) => s.extra is M ? null : '/',
  builder: (c, s) => view(),
);

final unchecked = GoRoute(path: '/unchecked', builder: (c, s) => view(args: s.extra as Args));
''';
    await _check(body, ['s.extra as Args']);
  }

  Future<void> test_disable_switches_the_rule_off() async {
    newFile(analysisOptionsPath, analysisOptionsContent(rules: [rule.name]) + 'codestyle_lints:\n  disable: [avoid_unchecked_route_extra]\n');
    const body = '''
final first = GoRoute(pageBuilder: (c, s) => page(view(visit: s.extra! as VisitModel)));
''';
    await _check(body);
  }
}
