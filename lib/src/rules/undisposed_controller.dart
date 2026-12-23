import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';

import '../declarations.dart';
import '../generated_code.dart';
import '../settings.dart';

/// A controller, a focus node or a notifier that a `State` creates is disposed by that `State`.
///
/// The rule looks at the instance fields of a class with `State` of `package:flutter` among its supertypes. A field is
/// created here when its initializer, or an assignment anywhere in the class, creates a `ChangeNotifier` or an
/// `AnimationController` of Flutter (`ChangeNotifier` also of `listen`). It is disposed when `dispose` is called or torn off on it, when it is passed to a
/// call whose name contains `dispose`, or when `dispose` of the `State` passes it on as an argument or a list element.
/// A field that receives an object from elsewhere (`widget.controller`) is not reported.
class UndisposedController extends AnalysisRule {
  static const LintCode code = LintCode(
    'undisposed_controller',
    "'{0}' is created by this State and never disposed.",
    correctionMessage: "Try calling '{0}.dispose()' in 'dispose'.",
    severity: DiagnosticSeverity.WARNING,
  );

  UndisposedController() : super(name: 'undisposed_controller', description: 'Dispose what a State creates.');

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (isRuleDisabled(context, name)) {
      return;
    }
    registry.addClassDeclaration(this, _Visitor(this, context));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.context);

  final AnalysisRule rule;
  final RuleContext context;

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    final element = node.declaredFragment?.element;
    if (element == null || !element.allSupertypes.any((type) => isType(type, 'flutter', 'State'))) {
      return;
    }
    final fields = <Element, VariableDeclaration>{};
    final created = <Element>{};
    for (final member in node.body.members) {
      if (member is! FieldDeclaration || member.isStatic) {
        continue;
      }
      for (final variable in member.fields.variables) {
        final field = variable.declaredFragment?.element;
        if (field == null) {
          continue;
        }
        fields[field] = variable;
        if (_createsDisposable(variable.initializer)) {
          created.add(field);
        }
      }
    }
    if (fields.isEmpty) {
      return;
    }
    final usage = _UsageCollector();
    node.body.accept(usage);
    created.addAll(usage.assigned.where(fields.containsKey));
    final leaked = created.difference(usage.disposed);
    if (leaked.isEmpty || isGeneratedCode(context, node)) {
      return;
    }
    for (final field in leaked) {
      final name = fields[field]!.name;
      rule.reportAtOffset(name.offset, name.length, arguments: [name.lexeme]);
    }
  }
}

/// The packages that declare `ChangeNotifier`: Flutter, and `listen`, where later Flutter releases moved it.
const _notifierPackages = ['flutter', 'listen'];

/// Whether [expression] is, or can be, a new object that has to be disposed.
bool _createsDisposable(Expression? expression) => switch (expression) {
  ParenthesizedExpression(:final expression) => _createsDisposable(expression),
  CascadeExpression(:final target) => _createsDisposable(target),
  ConditionalExpression(:final thenExpression, :final elseExpression) => _createsDisposable(thenExpression) || _createsDisposable(elseExpression),
  BinaryExpression(:final leftOperand, :final rightOperand) when expression.operator.lexeme == '??' =>
    _createsDisposable(leftOperand) || _createsDisposable(rightOperand),
  InstanceCreationExpression(staticType: InterfaceType(:final element)) =>
    _notifierPackages.any((package) => isSubtypeOf(element, package, 'ChangeNotifier')) || isSubtypeOf(element, 'flutter', 'AnimationController'),
  _ => false,
};

/// The field behind [element], when it is the getter or the setter of one.
Element? _variableOf(Element? element) => element is PropertyAccessorElement ? element.variable : element;

/// The field that [expression] reads: `field`, `this.field` or `field!`.
Element? _fieldOf(Expression? expression) => switch (expression) {
  SimpleIdentifier(:final element) => _variableOf(element),
  PropertyAccess(target: ThisExpression(), :final propertyName) => _variableOf(propertyName.element),
  PostfixExpression(:final operand) => _fieldOf(operand),
  ParenthesizedExpression(:final expression) => _fieldOf(expression),
  _ => null,
};

/// The fields a class body creates by assignment and the fields it disposes.
class _UsageCollector extends RecursiveAstVisitor<void> {
  final Set<Element> assigned = {};
  final Set<Element> disposed = {};
  bool _inDispose = false;

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    _inDispose = node.name.lexeme == 'dispose';
    super.visitMethodDeclaration(node);
    _inDispose = false;
  }

  @override
  void visitAssignmentExpression(AssignmentExpression node) {
    if (_createsDisposable(node.rightHandSide)) {
      final field = _variableOf(node.writeElement);
      if (field != null) {
        assigned.add(field);
      }
    }
    super.visitAssignmentExpression(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final name = node.methodName.name;
    if (name == 'dispose') {
      _dispose(node.realTarget);
    }
    if (_inDispose || name.toLowerCase().contains('dispose')) {
      for (final argument in node.argumentList.arguments) {
        _dispose(argument is NamedArgument ? argument.argumentExpression : argument as Expression);
      }
    }
    super.visitMethodInvocation(node);
  }

  @override
  void visitPrefixedIdentifier(PrefixedIdentifier node) {
    if (node.identifier.name == 'dispose') {
      _dispose(node.prefix);
    }
    super.visitPrefixedIdentifier(node);
  }

  @override
  void visitPropertyAccess(PropertyAccess node) {
    if (node.propertyName.name == 'dispose') {
      _dispose(node.realTarget);
    }
    super.visitPropertyAccess(node);
  }

  @override
  void visitListLiteral(ListLiteral node) {
    if (_inDispose) {
      for (final element in node.elements) {
        if (element is Expression) {
          _dispose(element);
        }
      }
    }
    super.visitListLiteral(node);
  }

  void _dispose(Expression? expression) {
    final field = _fieldOf(expression);
    if (field != null) {
      disposed.add(field);
    }
  }
}
