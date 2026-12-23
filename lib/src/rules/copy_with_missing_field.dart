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

/// A `copyWith` passes every value of the object to the copy.
///
/// In a `copyWith` that creates the class it returns, the rule reports each optional constructor parameter that has a field
/// of the same name (also an inherited or a private one) and is not passed: the copy silently takes the default. Required
/// parameters are checked by the compiler. A field that is not a constructor parameter is derived and is not reported, and
/// neither is a field that the body assigns after the creation, or the `key` of a widget.
class CopyWithMissingField extends AnalysisRule {
  static const LintCode code = LintCode(
    'copy_with_missing_field',
    "'copyWith' doesn't pass {0}: the copy takes the default value.",
    correctionMessage: 'Try passing {0} to the constructor.',
    severity: DiagnosticSeverity.WARNING,
  );

  CopyWithMissingField() : super(name: 'copy_with_missing_field', description: "Don't drop a field in 'copyWith'.");

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (isRuleDisabled(context, name)) {
      return;
    }
    registry.addMethodDeclaration(this, _Visitor(this, context));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.context);

  final AnalysisRule rule;
  final RuleContext context;

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    if (node.name.lexeme != 'copyWith' || node.isStatic) {
      return;
    }
    final returnType = node.returnType?.type;
    if (returnType is! InterfaceType) {
      return;
    }
    final body = _BodyCollector(returnType.element);
    node.body.accept(body);
    final missing = <String>{};
    for (final creation in body.creations) {
      missing.addAll(_missing(returnType.element, creation.$1, creation.$2).where((name) => !body.assigned.contains(name)));
    }
    if (missing.isEmpty || isGeneratedCode(context, node)) {
      return;
    }
    final names = missing.map((name) => "'$name'").join(', ');
    rule.reportAtOffset(node.name.offset, node.name.length, arguments: [names]);
  }
}

/// The optional parameters of [constructor] that hold a field of [owner] and are not in [arguments].
Iterable<String> _missing(InterfaceElement owner, ConstructorElement constructor, ArgumentList arguments) sync* {
  final named = <String>{};
  var positional = 0;
  for (final argument in arguments.arguments) {
    if (argument is NamedArgument) {
      named.add(argument.name.lexeme);
    } else {
      positional++;
    }
  }
  var index = 0;
  for (final parameter in constructor.formalParameters) {
    final name = parameter.name;
    final position = parameter.isPositional ? index++ : -1;
    if (name == null || parameter.isRequired || (parameter.isNamed ? named.contains(name) : position < positional)) {
      continue;
    }
    // The key is the identity of a widget, not a value that a copy carries.
    if (name == 'key' && isSubtypeOf(owner, 'flutter', 'Widget')) {
      continue;
    }
    if (_hasField(owner, name) || _hasField(owner, '_$name')) {
      yield name;
    }
  }
}

/// Whether [owner] or one of its supertypes declares an instance getter [name].
bool _hasField(InterfaceElement owner, String name) => [
  owner,
  for (final type in owner.allSupertypes) type.element,
].any((element) => element.getGetter(name) != null && !element.getGetter(name)!.isStatic);

/// The creations of [owner] in a `copyWith` body, and the names that the body assigns through a cascade or a variable.
class _BodyCollector extends RecursiveAstVisitor<void> {
  _BodyCollector(this.owner);

  final InterfaceElement owner;
  final List<(ConstructorElement, ArgumentList)> creations = [];
  final Set<String> assigned = {};

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    _add(node.constructorName.element, node.argumentList);
    super.visitInstanceCreationExpression(node);
  }

  @override
  void visitAssignmentExpression(AssignmentExpression node) {
    final name = switch (node.leftHandSide) {
      PropertyAccess(:final propertyName) => propertyName.name,
      PrefixedIdentifier(:final identifier) => identifier.name,
      _ => null,
    };
    if (name != null) {
      assigned.add(name.startsWith('_') ? name.substring(1) : name);
    }
    super.visitAssignmentExpression(node);
  }

  void _add(ConstructorElement? constructor, ArgumentList arguments) {
    if (constructor != null && constructor.enclosingElement.baseElement == owner.baseElement) {
      creations.add((constructor, arguments));
    }
  }
}
