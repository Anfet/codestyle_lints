import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';

import '../settings.dart';

/// A route that is built from `state.extra` without checking it: an object that a link or a restart does not restore.
///
/// go_router keeps `extra` only while the route is pushed in the app; a route restored from an address has no object.
/// The rule reports a read of `GoRouterState.extra` (`package:go_router`) inside the `builder` or `pageBuilder` of a
/// `GoRoute` when the read throws without the object: `state.extra!`, `state.extra as T` with a non-nullable `T`, and
/// `require(state.extra)` of `package:flutter_commons`, also followed by `as T`. The diagnostic sits on the name `extra`.
///
/// A read at any closure depth of the builder is checked. The read is accepted when the `redirect` of the same `GoRoute`
/// tests `extra` with `is`: either `state.extra` itself or a local variable initialized with it. The rule does not check
/// the type that is tested. A read that passes the object on (`arguments: state.extra`, `T.tryParse(state.extra)`), a
/// nullable cast (`as T?`), `is`, `switch` and a read outside the builder (`redirect`, a method of the router) are not
/// reported. The rule works as soon as the plugin is connected, without a project section; `disable` switches it off.
class AvoidUncheckedRouteExtra extends AnalysisRule {
  static const LintCode code = LintCode(
    'avoid_unchecked_route_extra',
    "Don't require an object in 'extra' when the route is built.",
    correctionMessage: "Try passing route values in path or query parameters, or check 'extra' with 'is' in the route's redirect.",
    severity: DiagnosticSeverity.WARNING,
  );

  AvoidUncheckedRouteExtra() : super(name: 'avoid_unchecked_route_extra', description: "Don't require an object in 'extra' when the route is built.");

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (isRuleDisabled(context, name)) {
      return;
    }
    registry.addSimpleIdentifier(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (node.name != 'extra' || !_isGoRouterStateExtra(node.element)) {
      return;
    }
    final access = node.parent;
    final isRead = (access is PrefixedIdentifier && access.identifier == node) || (access is PropertyAccess && access.propertyName == node);
    if (!isRead || access == null || !_isUncheckedRead(access)) {
      return;
    }
    final route = _enclosingBuilderRoute(access);
    if (route == null || _redirectChecksExtra(route)) {
      return;
    }
    if (_isIgnoredOnLineAbove(node)) {
      return;
    }
    rule.reportAtNode(node);
  }
}

/// `extra` of `GoRouterState` from `package:go_router`.
bool _isGoRouterStateExtra(Element? element) {
  final owner = element?.enclosingElement;
  return element != null && owner != null && owner.name == 'GoRouterState' && _isFromPackage(owner, 'go_router');
}

/// Whether the read [access] (`state.extra`) throws when the object is missing.
bool _isUncheckedRead(AstNode access) {
  AstNode read = access;
  while (read.parent is ParenthesizedExpression) {
    read = read.parent!;
  }
  final parent = read.parent;
  if (parent is PostfixExpression) {
    return parent.operator.lexeme == '!';
  }
  if (parent is AsExpression && parent.expression == read) {
    return !_isNullableType(parent.type);
  }
  if (parent is ArgumentList) {
    final call = parent.parent;
    return call is MethodInvocation && _isRequireCall(call) && parent.arguments.length == 1 && parent.arguments.first == read;
  }
  return false;
}

bool _isRequireCall(MethodInvocation call) {
  final function = call.methodName.element;
  return function is TopLevelFunctionElement && function.name == 'require' && _isFromPackage(function, 'flutter_commons');
}

bool _isNullableType(TypeAnnotation type) {
  return switch (type) {
    NamedType() => type.question != null,
    GenericFunctionType() => type.question != null,
    RecordTypeAnnotation() => type.question != null,
  };
}

/// The argument list of the `GoRoute` whose `builder` or `pageBuilder` contains [access] at any closure depth, or `null`.
ArgumentList? _enclosingBuilderRoute(AstNode access) {
  for (AstNode? node = access.parent; node != null; node = node.parent) {
    if (node is! FunctionExpression) {
      continue;
    }
    final argument = node.parent;
    if (argument is! NamedArgument || argument.argumentExpression != node) {
      continue;
    }
    final name = argument.name.lexeme;
    final arguments = argument.parent;
    if ((name != 'builder' && name != 'pageBuilder') || arguments is! ArgumentList) {
      continue;
    }
    if (_isGoRouteCall(arguments.parent)) {
      return arguments;
    }
  }
  return null;
}

bool _isGoRouteCall(AstNode? call) {
  if (call is InstanceCreationExpression) {
    final type = call.constructorName.type.type;
    return type is InterfaceType && _isGoRouteClass(type.element);
  }
  if (call is MethodInvocation) {
    final constructor = call.methodName.element;
    return constructor is ConstructorElement && _isGoRouteClass(constructor.enclosingElement);
  }
  return false;
}

bool _isGoRouteClass(Element? element) => element != null && element.name == 'GoRoute' && _isFromPackage(element, 'go_router');

/// Whether the `redirect` argument of the route tests `extra` with `is`: `state.extra is T`, or `local is T` where the
/// local variable is initialized with `state.extra` (matched by name).
bool _redirectChecksExtra(ArgumentList route) {
  final redirect = _namedArgument(route, 'redirect');
  if (redirect is! FunctionExpression) {
    return false;
  }
  final scan = _RedirectScan();
  redirect.body.accept(scan);
  return scan.checked;
}

Expression? _namedArgument(ArgumentList arguments, String name) {
  for (final argument in arguments.arguments) {
    if (argument is NamedArgument && argument.name.lexeme == name) {
      return argument.argumentExpression;
    }
  }
  return null;
}

class _RedirectScan extends RecursiveAstVisitor<void> {
  final _extraLocals = <String>{};
  bool checked = false;

  @override
  void visitVariableDeclaration(VariableDeclaration node) {
    final initializer = node.initializer;
    if (initializer != null && _isExtraRead(initializer)) {
      _extraLocals.add(node.name.lexeme);
    }
    super.visitVariableDeclaration(node);
  }

  @override
  void visitIsExpression(IsExpression node) {
    final tested = _unwrap(node.expression);
    if (_isExtraRead(tested) || (tested is SimpleIdentifier && _extraLocals.contains(tested.name))) {
      checked = true;
    }
    super.visitIsExpression(node);
  }

  static Expression _unwrap(Expression expression) {
    var result = expression;
    while (result is ParenthesizedExpression) {
      result = result.expression;
    }
    return result;
  }

  static bool _isExtraRead(Expression expression) {
    final value = _unwrap(expression);
    return (value is PrefixedIdentifier && value.identifier.name == 'extra') || (value is PropertyAccess && value.propertyName.name == 'extra');
  }
}

/// Whether the line above [node] holds `// ignore: avoid_unchecked_route_extra`.
///
/// The analyzer's own `ignore` comments do not filter the diagnostics of a plugin in `dart analyze`, so the documented
/// exception is read here, as `avoid_debug_print` does.
bool _isIgnoredOnLineAbove(AstNode node) {
  final unit = node.thisOrAncestorOfType<CompilationUnit>();
  if (unit == null) {
    return false;
  }
  final lines = unit.lineInfo;
  final line = lines.getLocation(node.offset).lineNumber;
  for (Token? token = unit.beginToken; token != null; token = token.isEof ? null : token.next) {
    for (Token? comment = token.precedingComments; comment != null; comment = comment.next) {
      if (lines.getLocation(comment.offset).lineNumber == line - 1 && _ignoresRule(comment.lexeme)) {
        return true;
      }
    }
  }
  return false;
}

/// Whether the comment [text] is `// ignore: ...` listing `avoid_unchecked_route_extra`.
bool _ignoresRule(String text) {
  final match = RegExp(r'^//\s*ignore:\s*(.*)$').firstMatch(text);
  return match != null && match.group(1)!.split(',').map((rule) => rule.trim()).contains('avoid_unchecked_route_extra');
}

bool _isFromPackage(Element element, String package) {
  final uri = element.library?.uri;
  return uri != null && uri.scheme == 'package' && uri.pathSegments.first == package;
}
