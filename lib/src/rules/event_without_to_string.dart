import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';

import '../bloc_events.dart';
import '../generated_code.dart';
import '../settings.dart';

/// A Bloc event with parameters has a `toString` that describes them, so the Bloc log shows what happened.
///
/// The rule reports the name of a concrete event class that declares an instance field while neither it nor a class or
/// mixin above it, `Object` aside, declares `toString`.
///
/// The rule is opt-in: it runs only when the project lists it under `codestyle_lints: enable:` in its `analysis_options.yaml`.
class EventWithoutToString extends AnalysisRule {
  static const LintCode code = LintCode(
    'event_without_to_string',
    "The event '{0}' has parameters but no 'toString'.",
    correctionMessage: "Try adding a 'toString' that names the parameters.",
    severity: DiagnosticSeverity.INFO,
  );

  EventWithoutToString() : super(name: 'event_without_to_string', description: "Give an event with parameters a 'toString'.");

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
    if (element == null || !isConcreteBlocEvent(element)) {
      return;
    }
    // A field without a declaration of its own is the backing of a getter.
    final hasParameters = element.fields.any(
      (field) => !field.isStatic && (field.isOriginDeclaration || field.isOriginDeclaringFormalParameter),
    );
    if (!hasParameters || _declaresToString(element) || isGeneratedCode(context, node)) {
      return;
    }
    final name = node.namePart.typeName;
    rule.reportAtOffset(name.offset, name.length, arguments: [name.lexeme]);
  }
}

/// Whether [element] or a class or mixin it inherits an implementation from, `Object` aside, declares `toString`.
bool _declaresToString(InterfaceElement element) {
  for (InterfaceElement? current = element; current != null && current.supertype != null; current = current.supertype?.element) {
    if (current.getMethod('toString') != null || current.mixins.any((mixin) => mixin.element.getMethod('toString') != null)) {
      return true;
    }
  }
  return false;
}
