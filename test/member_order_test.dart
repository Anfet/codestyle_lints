import 'package:analyzer_testing/src/analysis_rule/pub_package_resolution.dart' show ExpectedDiagnostic; // ignore: implementation_imports
import 'package:analyzer_testing/utilities/utilities.dart' show analysisOptionsContent;
import 'package:codestyle_lints/src/rules/member_order.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

import 'rule_test_base.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(MemberOrderTest);
  });
}

const _header = '''
import 'package:flutter/widgets.dart';

class PlansScreen extends StatefulWidget {
  State createState() => throw 0;
}

''';

const _widgetOrder =
    'Try ordering members: constructor and input fields, build, buildXxx, lifecycle, handlers, other methods, '
    'State fields, getters and static members.';

const _blocOrder =
    'Try ordering members: constructor, onInit and onClose, on<Event> handlers, other methods, fields, getters and static '
    'members.';

/// A `State` of `PlansScreen` named [name] with the [members].
String _state(String members, {String name = '_PlansScreenState'}) => 'class $name extends State<PlansScreen> {\n$members}\n';

/// A `BlocWidgetState` of `PlansScreen` with the [members]; the base class stands in for the one of `flutter_commons`.
String _blocWidgetState(String members) =>
    'abstract class BlocWidgetState<T> extends State<T> {}\n\n'
    'class _PlansScreenState extends BlocWidgetState<PlansScreen> {\n$members}\n';

/// A Bloc whose constructor registers the [handlers] with `on<PlansEvent>(...)`, followed by the [members].
String _bloc(String members, {List<String> handlers = const []}) {
  final registrations = [for (final handler in handlers) '    on<PlansEvent>($handler);\n'].join();
  return '''
class PlansEvent {}

class PlansBloc extends Bloc<PlansEvent, int> {
  PlansBloc() : super(0) {
$registrations  }

$members}
''';
}

@reflectiveTest
class MemberOrderTest extends CodestyleRuleTest {
  @override
  void setUp() {
    rule = MemberOrder();
    super.setUp();
    _writeOptions(enabled: true);
  }

  void _writeOptions({required bool enabled}) {
    final settings = enabled ? 'codestyle_lints:\n  enable: [${rule.name}]\n' : '';
    newFile(analysisOptionsPath, analysisOptionsContent(rules: [rule.name]) + settings);
  }

  /// [code] after the header; the `bloc` import is added for a Bloc or a Cubit.
  String _source(String code) =>
      code.contains(RegExp(r'extends (Bloc|Cubit)<')) ? "import 'package:bloc/bloc.dart';\n$_header$code" : '$_header$code';

  /// Asserts that [code] reports one advice at the member name that starts the first [fragment], with [message] and the
  /// [order].
  Future<void> _assertAdvice(String code, String fragment, String message, {String order = _widgetOrder}) async {
    final source = _source(code);
    final offset = source.indexOf(fragment, source.length - code.length);
    final name = RegExp(r'[\w.]+').matchAsPrefix(source, offset)!.group(0)!;
    await assertDiagnostics(source, [
      lint(offset, name.length, messageContainsAll: [message], correctionContains: order),
    ]);
  }

  /// Asserts that [code] reports one advice per entry of [expected]: at the member name that starts its fragment, found
  /// after the previous one, with its message.
  Future<void> _assertAdvices(String code, List<(String, String)> expected) async {
    final source = _source(code);
    var next = source.length - code.length;
    final diagnostics = <ExpectedDiagnostic>[];
    for (final (fragment, message) in expected) {
      final offset = source.indexOf(fragment, next);
      final length = RegExp(r'[\w.]+').matchAsPrefix(source, offset)!.group(0)!.length;
      next = offset + length;
      diagnostics.add(lint(offset, length, messageContainsAll: [message]));
    }
    await assertDiagnostics(source, diagnostics);
  }

  Future<void> _assertClean(String code) => assertNoDiagnostics(_source(code));

  // Contract.

  Future<void> test_state_with_fields_first_is_reported_on_lifecycle() => _assertAdvice(
    _state('''
  final controller = Object();

  void initState() {}

  Widget build(BuildContext context) => Widget();
'''),
    'initState',
    "'initState' (lifecycle) should come before fields.",
  );

  Future<void> test_state_in_style_order_is_not_reported() => _assertClean(
    _state('''
  Widget build(BuildContext context) => _buildHeader();

  Widget _buildHeader() => Widget();

  void initState() {}

  void dispose() {}

  void _onTap() {}

  void _load() {}

  final controller = Object();
'''),
  );

  Future<void> test_build_helper_and_its_handler_stay_together() => _assertClean(
    _state('''
  Widget build(BuildContext context) => _buildList();

  Widget _buildList() => Widget();

  void _onItemTap() {}

  Widget _buildFooter() => Widget();

  void initState() {}
'''),
  );

  Future<void> test_bloc_widget_state_build_content_after_on_create_bloc_is_reported() => _assertAdvice(
    _blocWidgetState('''
  Object onCreateBloc() => Object();

  Widget buildContent(BuildContext context) => Widget();
'''),
    'buildContent',
    "'buildContent' (build) should come before lifecycle methods.",
  );

  Future<void> test_bloc_widget_state_in_style_order_is_not_reported() => _assertClean(
    _blocWidgetState('''
  Widget buildContent(BuildContext context) => Widget();

  Object onCreateBloc() => Object();

  void onReactions() {}

  final controller = Object();
'''),
  );

  Future<void> test_bloc_widget_state_on_create_bloc_after_on_reactions_is_reported() => _assertAdvice(
    _blocWidgetState('''
  Widget buildContent(BuildContext context) => Widget();

  void onReactions() {}

  Object onCreateBloc() => Object();
'''),
    'onCreateBloc',
    "'onCreateBloc' (lifecycle) should come before handlers.",
  );

  Future<void> test_public_build_method_before_lifecycle_is_not_reported() => _assertClean(
    _state('''
  Widget build(BuildContext context) => buildCityField();

  Widget buildCityField() => Widget();

  void dispose() {}

  final controller = Object();
'''),
  );

  Future<void> test_public_build_method_and_its_handler_stay_together() => _assertClean(
    _state('''
  Widget build(BuildContext context) => buildList();

  Widget buildList() => Widget();

  void _onItemTap() {}

  Widget _buildFooter() => Widget();

  void initState() {}
'''),
  );

  Future<void> test_public_build_method_after_lifecycle_is_reported() => _assertAdvice(
    _state('''
  Widget build(BuildContext context) => Widget();

  void dispose() {}

  Widget buildCityField() => Widget();
'''),
    'buildCityField',
    "'buildCityField' (buildXxx method) should come before lifecycle methods.",
  );

  Future<void> test_stateless_widget_in_style_order_is_not_reported() => _assertClean('''
class PlanTile extends StatelessWidget {
  PlanTile(this.title);

  final String title;

  Widget build(BuildContext context) => Widget();

  static const x = 1;
}
''');

  Future<void> test_stateless_input_field_after_build_is_reported() => _assertAdvice(
    '''
class PlanTile extends StatelessWidget {
  PlanTile(this.title);

  Widget build(BuildContext context) => Widget();

  final String title;
}
''',
    'title;',
    "'title' (input field) should come before build.",
  );

  Future<void> test_bloc_in_style_order_is_not_reported() => _assertClean(
    _bloc(
      '''
  void onInit(PlansEvent event, Emitter<int> emit) {}

  void onRefresh(PlansEvent event, Emitter<int> emit) {}

  void _onLoad(PlansEvent event, Emitter<int> emit) {}

  void _helper() {}

  final cache = <int>[];
''',
      handlers: ['onInit', 'onRefresh', 'this._onLoad'],
    ),
  );

  Future<void> test_bloc_field_before_on_init_is_reported_on_on_init() => _assertAdvice(
    _bloc(
      '''
  final cache = <int>[];

  void onInit(PlansEvent event, Emitter<int> emit) {}

  void onRefresh(PlansEvent event, Emitter<int> emit) {}

  void _onLoad(PlansEvent event, Emitter<int> emit) {}
''',
      handlers: ['onInit', 'onRefresh', 'this._onLoad'],
    ),
    'onInit(PlansEvent',
    "'onInit' (onInit or onClose) should come before fields.",
    order: _blocOrder,
  );

  Future<void> test_other_class_is_not_reported() => _assertClean('''
class PlansInteractor {
  final cache = <int>[];

  void load() {}

  PlansInteractor();
}
''');

  Future<void> test_without_enable_key_nothing_is_reported() async {
    _writeOptions(enabled: false);
    await _assertClean(_state('  final controller = Object();\n\n  void initState() {}\n'));
  }

  Future<void> test_generated_code_is_not_reported() async {
    await assertNoDiagnostics(
      '// GENERATED CODE - DO NOT MODIFY BY HAND\n$_header${_state('  final controller = Object();\n\n  void initState() {}\n')}',
    );
  }

  Future<void> test_one_advice_per_class() => _assertAdvice(
    _state('''
  final controller = Object();

  void initState() {}

  void dispose() {}

  Widget build(BuildContext context) => Widget();
'''),
    'initState',
    "'initState' (lifecycle) should come before fields.",
  );

  // Ranks of a widget.

  Future<void> test_widget_rank_1_constructor_after_build_is_reported() => _assertAdvice(
    '''
class PlanTile extends StatelessWidget {
  Widget build(BuildContext context) => Widget();

  PlanTile.named();
}
''',
    'PlanTile.named',
    "'PlanTile.named' (constructor) should come before build.",
  );

  Future<void> test_widget_rank_2_build_content_and_create_state_after_lower_ranks_are_reported() => _assertAdvices(
    '''
${_state('  Widget _buildHeader() => Widget();\n\n  Widget buildContent(BuildContext context) => Widget();\n')}
class PlansList extends StatefulWidget {
  void _onTap() {}

  State createState() => throw 0;
}
''',
    [
      ('buildContent', "'buildContent' (build) should come before buildXxx methods."),
      ('createState', "'createState' (build) should come before handlers."),
    ],
  );

  Future<void> test_widget_rank_3_build_helper_after_lifecycle_is_reported() => _assertAdvice(
    _state('''
  void initState() {}

  Widget _buildHeader() => Widget();
'''),
    '_buildHeader',
    "'_buildHeader' (buildXxx method) should come before lifecycle methods.",
  );

  Future<void> test_widget_rank_4_lifecycle_after_handler_is_reported() {
    const names = [
      'initState',
      'didChangeDependencies',
      'didUpdateWidget',
      'activate',
      'deactivate',
      'dispose',
      'reassemble',
      'onCreateBloc',
      'onProvideBloc',
    ];
    return _assertAdvices(
      [for (final (index, name) in names.indexed) _state('  void _onTap() {}\n\n  void $name() {}\n', name: '_State$index')].join('\n'),
      [for (final name in names) ('$name()', "'$name' (lifecycle) should come before handlers.")],
    );
  }

  Future<void> test_widget_rank_5_handler_after_other_method_is_reported() => _assertAdvices(
    [
      for (final (index, name) in ['_onTap', 'onTap'].indexed) _state('  void _load() {}\n\n  void $name() {}\n', name: '_State$index'),
    ].join('\n'),
    [('_onTap()', "'_onTap' (handler) should come before other methods."), ('onTap()', "'onTap' (handler) should come before other methods.")],
  );

  Future<void> test_widget_handler_after_a_pair_counts_as_handler() => _assertAdvice(
    _state('''
  Widget _buildList() => Widget();

  void _onItemTap() {}

  void initState() {}

  void _onLongPress() {}

  Widget _buildFooter() => Widget();
'''),
    '_buildFooter',
    "'_buildFooter' (buildXxx method) should come before handlers.",
  );

  Future<void> test_widget_rank_6_other_method_after_state_member_is_reported() {
    const above = {
      'final controller = Object();': 'fields',
      'int get count => 0;': 'getters',
      'set count(int value) {}': 'setters',
      'static void show() {}': 'static members',
    };
    return _assertAdvices(
      [for (final (index, member) in above.keys.indexed) _state('  $member\n\n  void _load() {}\n', name: '_State$index')].join('\n'),
      [for (final group in above.values) ('_load', "'_load' (method) should come before $group.")],
    );
  }

  Future<void> test_widget_rank_7_state_members_after_methods_are_not_reported() => _assertClean(
    _state('''
  void _load() {}

  final controller = Object();

  int get count => 0;

  set count(int value) {}

  static const limit = 1;

  static void show() {}
'''),
  );

  Future<void> test_state_final_field_is_a_state_field_not_an_input() => _assertClean(
    _state('''
  Widget build(BuildContext context) => Widget();

  final controller = Object();
'''),
  );

  Future<void> test_primary_constructor_header_is_rank_1() => _assertClean('''
class PlanTile(final String title) extends StatelessWidget {
  Widget build(BuildContext context) => Widget();

  static const x = 1;
}
''');

  // Ranks of a Bloc.

  Future<void> test_bloc_rank_1_constructor_after_on_init_is_reported() => _assertAdvice(
    '''
class PlansCubit extends Cubit<int> {
  void onInit() {}

  PlansCubit() : super(0);
}
''',
    'PlansCubit()',
    "'PlansCubit' (constructor) should come before onInit and onClose.",
    order: _blocOrder,
  );

  Future<void> test_bloc_rank_2_on_close_after_event_handler_is_reported() => _assertAdvice(
    _bloc(
      '''
  void onRefresh(PlansEvent event, Emitter<int> emit) {}

  void onClose() {}
''',
      handlers: ['onRefresh'],
    ),
    'onClose',
    "'onClose' (onInit or onClose) should come before event handlers.",
    order: _blocOrder,
  );

  Future<void> test_bloc_rank_3_event_handler_after_other_method_is_reported() => _assertAdvice(
    _bloc(
      '''
  void _helper() {}

  void _onLoad(PlansEvent event, Emitter<int> emit) {}
''',
      handlers: ['this._onLoad'],
    ),
    '_onLoad(PlansEvent',
    "'_onLoad' (event handler) should come before other methods.",
    order: _blocOrder,
  );

  Future<void> test_bloc_unregistered_on_method_is_an_other_method() => _assertClean(
    _bloc('''
  void _helper() {}

  void onSomething() {}
'''),
  );

  Future<void> test_bloc_rank_6_close_after_field_is_reported() => _assertAdvice(
    _bloc('''
  final cache = <int>[];

  Future<void> close() async {}
'''),
    'close()',
    "'close' (method) should come before fields.",
    order: _blocOrder,
  );

  Future<void> test_bloc_rank_7_members_after_methods_are_not_reported() => _assertClean(
    _bloc('''
  Future<void> close() async {}

  final cache = <int>[];

  int get count => 0;

  static const limit = 1;
'''),
  );
}
