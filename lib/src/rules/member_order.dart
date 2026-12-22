import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';

import '../generated_code.dart';
import '../settings.dart';

/// The members of a widget, a `State` or a Bloc go in the order of the code style: what the class takes and shows first,
/// its fields last.
///
/// Each member gets a rank by its kind and name (see `_widgetCategory` and `_blocCategory`). The first member whose rank is
/// lower than the highest rank above it is reported, once per class. A handler right after a `buildXxx` method counts as
/// that method: the two may stay together. The order of the `buildXxx` methods among themselves is not checked.
///
/// A widget is a class with `StatelessWidget`, `StatefulWidget` or `State` of `package:flutter` among its supertypes, a
/// Bloc one with `BlocBase` of `package:bloc`. Other classes and generated code are not reported.
///
/// The rule is opt-in: it runs only when the project lists it under `codestyle_lints: enable:` in its `analysis_options.yaml`.
class MemberOrder extends AnalysisRule {
  static const LintCode code = LintCode(
    'member_order',
    "'{0}' ({1}) should come before {2}.",
    correctionMessage: 'Try ordering members: {3}.',
    severity: DiagnosticSeverity.INFO,
  );

  MemberOrder()
    : super(
        name: 'member_order',
        description: 'Order the members of a widget, a State or a Bloc as the code style does.',
      );

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (!isRuleEnabled(context, name)) {
      return;
    }
    registry.addClassDeclaration(this, _Visitor(this, context));
  }
}

/// The member order of a widget or a `State`, as the correction names it.
const _widgetOrder =
    'constructor and input fields, build, buildXxx, lifecycle, handlers, other methods, '
    'State fields, getters and static members';

/// The member order of a Bloc or a Cubit, as the correction names it.
const _blocOrder = 'constructor, onInit and onClose, on<Event> handlers, other methods, fields, getters and static members';

/// A kind of member with its [rank]: [label] names the reported member, [group] the kind it should come before.
class _Category {
  const _Category(this.rank, this.label, this.group);

  final int rank;
  final String label;
  final String group;
}

const _constructor = _Category(1, 'constructor', 'the constructor');
const _inputField = _Category(1, 'input field', 'input fields');
const _build = _Category(2, 'build', 'build');
const _buildHelper = _Category(3, 'buildXxx method', 'buildXxx methods');
const _lifecycle = _Category(4, 'lifecycle', 'lifecycle methods');
const _handler = _Category(5, 'handler', 'handlers');
const _blocLifecycle = _Category(2, 'onInit or onClose', 'onInit and onClose');
const _eventHandler = _Category(3, 'event handler', 'event handlers');
const _method = _Category(6, 'method', 'other methods');
const _field = _Category(7, 'field', 'fields');
const _getter = _Category(7, 'getter', 'getters');
const _setter = _Category(7, 'setter', 'setters');
const _static = _Category(7, 'static member', 'static members');

/// The rank of a handler that directly follows a `buildXxx` method: the pair stays together.
const _pairedHandlerRank = 3;

/// The lifecycle of a widget, with the hooks of `BlocWidgetState` that give the widget its Bloc.
const _lifecycleMethods = {
  'initState',
  'didChangeDependencies',
  'didUpdateWidget',
  'activate',
  'deactivate',
  'dispose',
  'reassemble',
  'onCreateBloc',
  'onProvideBloc',
};

/// A composition method, private or public; `build` and `buildContent` are matched before it.
final _buildHelperName = RegExp(r'^_?build[A-Z0-9_]');
final _handlerName = RegExp(r'^_?on[A-Z]');

enum _ClassKind { widget, state, bloc }

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.context);

  final AnalysisRule rule;
  final RuleContext context;

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    final element = node.declaredFragment?.element;
    final kind = element == null ? null : _classKind(element);
    if (kind == null || isGeneratedCode(context, node)) {
      return;
    }
    final members = node.body.members;
    final eventHandlers = kind == _ClassKind.bloc ? _registeredHandlers(members) : const <String>{};
    _Category? previous;
    _Category? highest;
    var highestRank = 0;
    for (final member in members) {
      final category = kind == _ClassKind.bloc ? _blocCategory(member, eventHandlers) : _widgetCategory(member, kind);
      final rank = category == _handler && previous == _buildHelper ? _pairedHandlerRank : category.rank;
      previous = category;
      if (rank < highestRank) {
        final (offset, length, name) = _nameOf(member, node);
        rule.reportAtOffset(
          offset,
          length,
          arguments: [name, category.label, highest!.group, kind == _ClassKind.bloc ? _blocOrder : _widgetOrder],
        );
        return;
      }
      if (rank > highestRank) {
        highestRank = rank;
        highest = category;
      }
    }
  }
}

/// The kind of [element] for this rule, or `null` when it is neither a widget, a `State` nor a Bloc.
_ClassKind? _classKind(InterfaceElement element) {
  for (final type in element.allSupertypes) {
    if (_isFrom(type, 'flutter', 'State')) {
      return _ClassKind.state;
    }
    if (_isFrom(type, 'flutter', 'StatelessWidget') || _isFrom(type, 'flutter', 'StatefulWidget')) {
      return _ClassKind.widget;
    }
    if (_isFrom(type, 'bloc', 'BlocBase')) {
      return _ClassKind.bloc;
    }
  }
  return null;
}

bool _isFrom(InterfaceType type, String package, String name) {
  final uri = type.element.library.uri;
  return type.element.name == name && uri.scheme == 'package' && uri.pathSegments.first == package;
}

_Category _widgetCategory(ClassMember member, _ClassKind kind) => switch (member) {
  ConstructorDeclaration() || PrimaryConstructorBody() => _constructor,
  FieldDeclaration(isStatic: true) => _static,
  FieldDeclaration(:final fields) => kind == _ClassKind.widget && fields.isFinal ? _inputField : _field,
  MethodDeclaration() => _widgetMethodCategory(member),
};

_Category _widgetMethodCategory(MethodDeclaration method) {
  final name = method.name.lexeme;
  return switch (method) {
    MethodDeclaration(isStatic: true) => _static,
    MethodDeclaration(isGetter: true) => _getter,
    MethodDeclaration(isSetter: true) => _setter,
    _ when name == 'build' || name == 'buildContent' || name == 'createState' => _build,
    _ when _buildHelperName.hasMatch(name) => _buildHelper,
    _ when _lifecycleMethods.contains(name) => _lifecycle,
    _ when _handlerName.hasMatch(name) => _handler,
    _ => _method,
  };
}

_Category _blocCategory(ClassMember member, Set<String> eventHandlers) => switch (member) {
  ConstructorDeclaration() || PrimaryConstructorBody() => _constructor,
  FieldDeclaration(isStatic: true) => _static,
  FieldDeclaration() => _field,
  MethodDeclaration(isStatic: true) => _static,
  MethodDeclaration(isGetter: true) => _getter,
  MethodDeclaration(isSetter: true) => _setter,
  MethodDeclaration(:final name) when name.lexeme == 'onInit' || name.lexeme == 'onClose' => _blocLifecycle,
  MethodDeclaration(:final name) when eventHandlers.contains(name.lexeme) => _eventHandler,
  MethodDeclaration() => _method,
};

/// The names of the methods that the constructors of a Bloc pass to `on<X>(...)`.
Set<String> _registeredHandlers(List<ClassMember> members) {
  final collector = _RegistrationCollector();
  for (final member in members) {
    switch (member) {
      case ConstructorDeclaration(:final body) || PrimaryConstructorBody(:final body):
        body.accept(collector);
      default:
    }
  }
  return collector.handlers;
}

class _RegistrationCollector extends RecursiveAstVisitor<void> {
  final Set<String> handlers = {};

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final target = node.realTarget;
    final arguments = node.argumentList.arguments;
    if (node.methodName.name == 'on' && (target == null || target is ThisExpression) && arguments.isNotEmpty) {
      switch (arguments.first) {
        case SimpleIdentifier(:final name):
          handlers.add(name);
        case PropertyAccess(target: ThisExpression(), :final propertyName):
          handlers.add(propertyName.name);
        default:
      }
    }
    super.visitMethodInvocation(node);
  }
}

/// The range to report on [member] of [declaration] and the member's name in the message.
(int, int, String) _nameOf(ClassMember member, ClassDeclaration declaration) {
  final className = declaration.namePart.typeName.lexeme;
  switch (member) {
    case ConstructorDeclaration(:final name, :final errorRange):
      return (errorRange.offset, errorRange.length, name == null ? className : '$className.${name.lexeme}');
    case PrimaryConstructorBody(:final thisKeyword):
      return (thisKeyword.offset, thisKeyword.length, className);
    case FieldDeclaration(:final fields):
      final name = fields.variables.first.name;
      return (name.offset, name.length, name.lexeme);
    case MethodDeclaration(:final name):
      return (name.offset, name.length, name.lexeme);
  }
}
