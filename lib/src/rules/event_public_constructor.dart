import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/error/error.dart';

import '../bloc_events.dart';
import '../generated_code.dart';
import '../settings.dart';

/// A child Bloc event has private constructors: it is created through the factories of its parent.
///
/// The rule reports the first public constructor, or the class name for the implicit one, of a concrete class that extends
/// or implements another event class with `BlocEvent` of `flutter_commons`. A private class and an event that implements
/// `BlocEvent` directly are not reported.
///
/// The rule is opt-in: it runs only when the project lists it under `codestyle_lints: enable:` in its `analysis_options.yaml`.
class EventPublicConstructor extends AnalysisRule {
  static const LintCode code = LintCode(
    'event_public_constructor',
    "The event '{0}' can be created without its parent.",
    correctionMessage: "Try making the constructor private and adding a redirecting factory to the parent event.",
    severity: DiagnosticSeverity.INFO,
  );

  EventPublicConstructor() : super(name: 'event_public_constructor', description: 'Create a child event through its parent factory.');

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

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.context);

  final AnalysisRule rule;
  final RuleContext context;

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    final element = node.declaredFragment?.element;
    final name = node.namePart.typeName;
    if (element == null || element.isPrivate || !isConcreteBlocEvent(element) || !hasParentEvent(element)) {
      return;
    }
    if (element.constructors.every((constructor) => constructor.isPrivate) || isGeneratedCode(context, node)) {
      return;
    }
    for (final member in node.body.members) {
      if (member is ConstructorDeclaration && !(member.declaredFragment?.element.isPrivate ?? true)) {
        final range = member.errorRange;
        rule.reportAtOffset(range.offset, range.length, arguments: [name.lexeme]);
        return;
      }
    }
    rule.reportAtOffset(name.offset, name.length, arguments: [name.lexeme]);
  }
}
