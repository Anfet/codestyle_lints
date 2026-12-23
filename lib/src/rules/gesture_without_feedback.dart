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

/// A tap on a `GestureDetector` gives the platform feedback: unlike `InkWell`, the detector gives none by itself.
///
/// The rule reports `onTap` of a Flutter `GestureDetector` when its handler neither calls `Feedback.forTap` nor is wrapped
/// with `Feedback.wrapForTap`. The handler is a closure, or a method or function of the same file, also one that the
/// handler calls. A callback that comes from elsewhere (`widget.onTap`) is reported: the detector is the place that knows
/// it was tapped. A `null` handler, an empty one and one that only removes the focus are not reported.
///
/// The rule is opt-in: it runs only when the project lists it under `codestyle_lints: enable:` in its `analysis_options.yaml`.
class GestureWithoutFeedback extends AnalysisRule {
  static const LintCode code = LintCode(
    'gesture_without_feedback',
    "Give feedback on a tap of a 'GestureDetector'.",
    correctionMessage: "Try calling 'Feedback.forTap(context)' in the handler, or 'Feedback.wrapForTap(handler, context)'.",
    severity: DiagnosticSeverity.INFO,
  );

  GestureWithoutFeedback() : super(name: 'gesture_without_feedback', description: 'Call Feedback.forTap on a tap.');

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (!isRuleEnabled(context, name)) {
      return;
    }
    registry.addInstanceCreationExpression(this, _Visitor(this, context));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.context);

  final AnalysisRule rule;
  final RuleContext context;

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    final type = node.staticType;
    if (type is! InterfaceType || !isType(type, 'flutter', 'GestureDetector')) {
      return;
    }
    final onTap = node.argumentList.arguments.whereType<NamedArgument>().where((argument) => argument.name.lexeme == 'onTap').firstOrNull;
    final unit = node.thisOrAncestorOfType<CompilationUnit>();
    if (onTap == null || unit == null || _Handlers(unit).givesFeedback(onTap.argumentExpression) || isGeneratedCode(context, node)) {
      return;
    }
    rule.reportAtOffset(onTap.name.offset, onTap.name.length);
  }
}

/// Follows the handlers of one file to a `Feedback` call.
class _Handlers {
  _Handlers(CompilationUnit unit) {
    unit.accept(_DeclarationCollector(bodies));
  }

  /// The bodies of the methods and functions declared in the file.
  final Map<Element, FunctionBody> bodies = {};

  final Set<Element> _visited = {};

  /// Whether a tap handled by [handler] gives feedback, or needs none.
  bool givesFeedback(Expression handler) => switch (handler) {
    NullLiteral() => true,
    ParenthesizedExpression(:final expression) => givesFeedback(expression),
    ConditionalExpression(:final thenExpression, :final elseExpression) => givesFeedback(thenExpression) && givesFeedback(elseExpression),
    BinaryExpression(:final leftOperand, :final rightOperand) => givesFeedback(leftOperand) && givesFeedback(rightOperand),
    MethodInvocation() => _isFeedback(handler),
    FunctionExpression(:final body) => _needsNone(body) || _callsFeedback(body),
    SimpleIdentifier(:final element) => _declarationGivesFeedback(element),
    PrefixedIdentifier(:final element) => _declarationGivesFeedback(element),
    PropertyAccess(:final propertyName) => _declarationGivesFeedback(propertyName.element),
    _ => false,
  };

  /// Whether the handler [element] declared in this file gives feedback, or needs none.
  bool _declarationGivesFeedback(Element? element) {
    final body = bodies[element?.baseElement];
    return body != null && (_needsNone(body) || _declarationCalls(element));
  }

  bool _declarationCalls(Element? element) {
    final declaration = element?.baseElement;
    final body = bodies[declaration];
    return body != null && _visited.add(declaration!) && _callsFeedback(body);
  }

  bool _callsFeedback(FunctionBody body) {
    final calls = _CallCollector();
    body.accept(calls);
    return calls.invocations.any((call) => _isFeedback(call) || _declarationCalls(call.methodName.element));
  }
}

bool _isFeedback(MethodInvocation call) {
  final element = call.methodName.element;
  final owner = element?.enclosingElement;
  return (element?.name == 'forTap' || element?.name == 'wrapForTap') && owner?.name == 'Feedback' && isFromPackage(owner!, 'flutter');
}

/// Whether a handler with [body] does nothing a user would expect a click for: it is empty or only removes the focus.
bool _needsNone(FunctionBody body) {
  final expressions = switch (body) {
    ExpressionFunctionBody(:final expression) => [expression],
    BlockFunctionBody(:final block) when block.statements.every((statement) => statement is ExpressionStatement) => [
      for (final statement in block.statements) (statement as ExpressionStatement).expression,
    ],
    _ => null,
  };
  return expressions != null && expressions.every(_removesFocus);
}

/// Whether [expression] is `unfocus()`, or `requestFocus(FocusNode())`, which closes the keyboard the same way.
bool _removesFocus(Expression expression) =>
    expression is MethodInvocation &&
    (expression.methodName.name == 'unfocus' ||
        (expression.methodName.name == 'requestFocus' && expression.argumentList.arguments.firstOrNull is InstanceCreationExpression));

class _DeclarationCollector extends RecursiveAstVisitor<void> {
  _DeclarationCollector(this.bodies);

  final Map<Element, FunctionBody> bodies;

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    if (node.declaredFragment?.element case final element?) {
      bodies[element] = node.body;
    }
    super.visitMethodDeclaration(node);
  }

  @override
  void visitFunctionDeclaration(FunctionDeclaration node) {
    if (node.declaredFragment?.element case final element?) {
      bodies[element] = node.functionExpression.body;
    }
    super.visitFunctionDeclaration(node);
  }
}

class _CallCollector extends RecursiveAstVisitor<void> {
  final List<MethodInvocation> invocations = [];

  @override
  void visitMethodInvocation(MethodInvocation node) {
    invocations.add(node);
    super.visitMethodInvocation(node);
  }
}
