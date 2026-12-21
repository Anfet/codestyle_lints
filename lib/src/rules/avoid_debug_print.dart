import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';

import '../settings.dart';

/// Flutter's `debugPrint` writes to the console without the project's logger; a call should go through the logger.
///
/// `debugPrint` is a top-level variable of function type in `package:flutter`, so the rule looks at the call of a
/// name whose element is that top-level getter of `package:flutter`. The diagnostic sits on the name `debugPrint`
/// in the call. A method or a local name `debugPrint`, a parameter, a top-level `debugPrint` of another package,
/// an assignment to it and a read without a call are not reported. `print` is left to `avoid_print`.
class AvoidDebugPrint extends AnalysisRule {
  static const LintCode code = LintCode(
    'avoid_debug_print',
    "Don't print with 'debugPrint'.",
    correctionMessage: "Try logging through the project's logger, such as the 'Logging' mixin.",
    severity: DiagnosticSeverity.WARNING,
  );

  AvoidDebugPrint() : super(name: 'avoid_debug_print', description: "Don't print with 'debugPrint'.");

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (isRuleDisabled(context, name)) {
      return;
    }
    final visitor = _Visitor(this);
    registry.addMethodInvocation(this, visitor);
    registry.addFunctionExpressionInvocation(this, visitor);
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    _check(node, node.methodName);
  }

  @override
  void visitFunctionExpressionInvocation(FunctionExpressionInvocation node) {
    final function = node.function;
    final name = switch (function) {
      SimpleIdentifier() => function,
      PrefixedIdentifier() => function.identifier,
      _ => null,
    };
    if (name != null) {
      _check(node, name);
    }
  }

  void _check(AstNode call, SimpleIdentifier name) {
    if (name.name != 'debugPrint') {
      return;
    }
    final element = name.element;
    if (element is! PropertyAccessorElement || element.enclosingElement is! LibraryElement) {
      return;
    }
    final uri = element.library.uri;
    if (uri.scheme == 'package' && uri.pathSegments.first == 'flutter' && !_isIgnoredOnLineAbove(call)) {
      rule.reportAtOffset(name.offset, name.length);
    }
  }

  /// Whether the line above [call] holds `// ignore: avoid_debug_print`.
  ///
  /// The analyzer's own `ignore` comments do not filter the diagnostics of a plugin in `dart analyze`, so the
  /// documented exception for a tool that reads `debugPrint` output is read here.
  bool _isIgnoredOnLineAbove(AstNode call) {
    final unit = call.thisOrAncestorOfType<CompilationUnit>();
    if (unit == null) {
      return false;
    }
    final lines = unit.lineInfo;
    final line = lines.getLocation(call.offset).lineNumber;
    for (Token? comment = call.beginToken.precedingComments; comment != null; comment = comment.next) {
      if (lines.getLocation(comment.offset).lineNumber == line - 1 && _ignoresRule(comment.lexeme)) {
        return true;
      }
    }
    return false;
  }
}

/// Whether the comment [text] is `// ignore: ...` listing `avoid_debug_print`.
bool _ignoresRule(String text) {
  final match = RegExp(r'^//\s*ignore:\s*(.*)$').firstMatch(text);
  return match != null && match.group(1)!.split(',').map((rule) => rule.trim()).contains('avoid_debug_print');
}
