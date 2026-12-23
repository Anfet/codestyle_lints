import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';

import '../generated_code.dart';
import '../settings.dart';

/// A `catch` that drops the error without a trace: it does something, but neither logs, nor passes the error on, nor says why.
///
/// The rule reports the `catch` keyword of a clause whose block has statements and no comment, does not read the exception
/// or the stack trace, does not `throw` or `rethrow`, and calls nothing that is named as a log or an error report. A clause
/// of a specific type (`on FormatException catch (_)`) handles an expected error and is not reported; `on Object` and
/// `on Exception` are. An empty block is left to `avoid_silent_catch` and `empty_catches`.
///
/// The rule is opt-in: it runs only when the project lists it under `codestyle_lints: enable:` in its `analysis_options.yaml`.
class AvoidQuietCatch extends AnalysisRule {
  static const LintCode code = LintCode(
    'avoid_quiet_catch',
    "Don't drop an error without a trace.",
    correctionMessage: "Try logging it with warn(...), passing the stack trace, or explain in a comment why it isn't logged.",
    severity: DiagnosticSeverity.INFO,
  );

  AvoidQuietCatch() : super(name: 'avoid_quiet_catch', description: "Don't drop an error without a trace.");

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (!isRuleEnabled(context, name)) {
      return;
    }
    registry.addCatchClause(this, _Visitor(this, context));
  }
}

/// The exception types that say nothing about which error is expected.
const _broadTypes = {'Object', 'Exception', 'Error', 'dynamic'};

/// Names of calls that leave a trace of the error.
final _logName = RegExp(r'^(warn\w*|log\w*|trace|verbose|debug|info|severe|critical|wtf|record\w*Error|report\w*Error)$');

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.context);

  final AnalysisRule rule;
  final RuleContext context;

  @override
  void visitCatchClause(CatchClause node) {
    final keyword = node.catchKeyword;
    final type = node.exceptionType;
    if (keyword == null || node.body.statements.isEmpty || (type != null && !_broadTypes.contains(type.toSource()))) {
      return;
    }
    if (_hasComment(node.body)) {
      return;
    }
    final parameters = <Element>{
      ?node.exceptionParameter?.declaredFragment?.element,
      ?node.stackTraceParameter?.declaredFragment?.element,
    };
    final trace = _TraceFinder(parameters);
    node.body.accept(trace);
    if (!trace.found && !isGeneratedCode(context, node)) {
      rule.reportAtOffset(keyword.offset, keyword.length);
    }
  }
}

/// Whether there is a comment between the braces of [block].
bool _hasComment(Block block) {
  for (Token? token = block.leftBracket.next; token != null; token = token.next) {
    if (token.precedingComments != null) {
      return true;
    }
    if (token == block.rightBracket) {
      break;
    }
  }
  return false;
}

/// Finds anything in a catch block that keeps the error: a read of it, a `throw` or a log call.
class _TraceFinder extends RecursiveAstVisitor<void> {
  _TraceFinder(this.parameters);

  final Set<Element> parameters;
  bool found = false;

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) => found = found || parameters.contains(node.element);

  @override
  void visitThrowExpression(ThrowExpression node) => found = true;

  @override
  void visitRethrowExpression(RethrowExpression node) => found = true;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    found = found || _logName.hasMatch(node.methodName.name);
    super.visitMethodInvocation(node);
  }
}
