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

/// A Flutter `Row` or `Column` must name its `mainAxisSize` and `crossAxisAlignment` arguments.
///
/// The rule reports a creation of the `Row` or `Column` class of the `flutter` package that does not pass
/// one of the two arguments by name. It reports once per constructor call, on the class name, and names the
/// missing arguments. The correction is the same arguments with the values Flutter uses by default
/// (`MainAxisSize.max`, `CrossAxisAlignment.center`), so adding it keeps the current layout.
///
/// Classes named `Row` or `Column` from other libraries (for example `pw.Row` of `package:pdf`), `Flex`, `Wrap`
/// and calls without the two arguments of a `Row` or `Column` that is not created here are not reported.
class SpecifyRowColumnAxes extends AnalysisRule {
  static const LintCode code = LintCode(
    'specify_row_column_axes',
    "'{0}' doesn't set {1}.",
    correctionMessage: 'Try adding {2} to keep the current layout.',
    severity: DiagnosticSeverity.WARNING,
  );

  SpecifyRowColumnAxes() : super(name: 'specify_row_column_axes', description: 'Specify the main and cross axes of Flutter Row and Column.');

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (isRuleDisabled(context, name)) {
      return;
    }
    final visitor = _Visitor(this);
    registry.addInstanceCreationExpression(this, visitor);
    registry.addMethodInvocation(this, visitor);
  }
}

const _mainAxisSize = 'mainAxisSize';
const _crossAxisAlignment = 'crossAxisAlignment';
const _defaultMainAxisSize = 'mainAxisSize: MainAxisSize.max';
const _defaultCrossAxisAlignment = 'crossAxisAlignment: CrossAxisAlignment.center';

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    final type = node.constructorName.type;
    final dartType = type.type;
    if (dartType is InterfaceType) {
      _check(dartType.element, type.name, node.argumentList);
    }
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final constructor = node.methodName.element;
    if (constructor is ConstructorElement) {
      _check(constructor.enclosingElement, node.methodName.token, node.argumentList);
    }
  }

  /// Reports the missing arguments of [arguments] on the class name [className].
  void _check(Element owner, Token className, ArgumentList arguments) {
    if (!_isFlutterRowOrColumn(owner)) {
      return;
    }
    final named = {
      for (final argument in arguments.arguments)
        if (argument is NamedArgument) argument.name.lexeme,
    };
    final missing = [
      if (!named.contains(_mainAxisSize)) _mainAxisSize,
      if (!named.contains(_crossAxisAlignment)) _crossAxisAlignment,
    ];
    if (missing.isEmpty) {
      return;
    }
    final names = missing.map((name) => "'$name'").join(' and ');
    final defaults = [
      if (missing.contains(_mainAxisSize)) _defaultMainAxisSize,
      if (missing.contains(_crossAxisAlignment)) _defaultCrossAxisAlignment,
    ].join(', ');
    rule.reportAtOffset(className.offset, className.length, arguments: [className.lexeme, names, "'$defaults'"]);
  }
}

/// Whether [element] is the `Row` or `Column` class declared by the `flutter` package.
bool _isFlutterRowOrColumn(Element element) {
  final name = element.name;
  if (name != 'Row' && name != 'Column') {
    return false;
  }
  final uri = element.library?.uri;
  return uri != null && uri.scheme == 'package' && uri.pathSegments.first == 'flutter';
}
