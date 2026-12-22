import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';

import '../settings.dart';

/// A Bloc event must name the action, not start with `On`: `On` is the prefix of the shared `OnInit` only.
///
/// The rule reports the name of a class whose name starts with `On` followed by an uppercase letter and which has
/// `BlocEvent` of `flutter_commons` among its supertypes (`class OnShopTapped extends ShopListEvents`, where
/// `ShopListEvents implements BlocEvent`). `OnInit` of `flutter_commons` is not reported; a local class named `OnInit`
/// is. A `BlocEvent` of another package, a class without `BlocEvent` and names such as `Online` or `Once` are not
/// reported.
class AvoidOnPrefixedEvent extends AnalysisRule {
  static const LintCode code = LintCode(
    'avoid_on_prefixed_event',
    "Don't start an event name with 'On'.",
    correctionMessage: "Try naming the action itself, such as 'ShopTapped'; only the shared OnInit starts with 'On'.",
    severity: DiagnosticSeverity.WARNING,
  );

  AvoidOnPrefixedEvent() : super(name: 'avoid_on_prefixed_event', description: "Don't start an event name with 'On'.");

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (isRuleDisabled(context, name)) {
      return;
    }
    registry.addClassDeclaration(this, _Visitor(this));
  }
}

final _onPrefixedName = RegExp(r'^On[A-Z]');

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    final name = node.namePart.typeName;
    if (!_onPrefixedName.hasMatch(name.lexeme)) {
      return;
    }
    final element = node.declaredFragment?.element;
    if (element == null || !element.allSupertypes.any(_isBlocEvent)) {
      return;
    }
    if (name.lexeme == 'OnInit' && _isFromPackage(element, 'flutter_commons')) {
      return;
    }
    rule.reportAtOffset(name.offset, name.length);
  }
}

bool _isBlocEvent(InterfaceType type) => type.element.name == 'BlocEvent' && _isFromPackage(type.element, 'flutter_commons');

bool _isFromPackage(Element element, String package) {
  final uri = element.library?.uri;
  return uri != null && uri.scheme == 'package' && uri.pathSegments.first == package;
}
