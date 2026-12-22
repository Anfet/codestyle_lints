import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';

import '../path_patterns.dart';
import '../settings.dart';

/// Navigation that goes around the project router: a `Navigator` or go_router call outside the places the project allows.
///
/// The rule works as soon as the plugin is connected: the plugin does not know the call the project accepts, but it
/// names the bypass itself. The project's `codestyle_lints: avoid_router_bypass:` section is optional and adds `hint`
/// (the replacement, shown as the correction; the default is "Navigate through the project router.") and the
/// exceptions: `allow` (globs of files from the package root that are not checked) and `allow_in_dialog_builder`.
/// Without the section nothing is allowed, the project's own router file included. `disable` switches the rule off.
///
/// The rule looks at the element of the called method, not at names. It reports a navigation method of
/// `NavigatorState`, a static navigation method of `Navigator`, a navigation method of `GoRouter` and a navigation
/// method of the go_router extension on `BuildContext`, on the method name. Reading the state (`Navigator.of`,
/// `canPop`, `GoRouter.of(context).state`, `GoRouter.maybeOf`) is not navigation. A call inside the `builder` of a
/// modal-window function (`showDialog`, `showModalBottomSheet`...) is skipped when `allow_in_dialog_builder` is `true`.
/// A call in the body of a class annotated with `@codestyleRouter` (a bare identifier without arguments) is not reported.
class AvoidRouterBypass extends AnalysisRule {
  static const LintCode code = LintCode(
    'avoid_router_bypass',
    "Don't navigate with '{0}' outside the project router.",
    correctionMessage: '{1}',
    severity: DiagnosticSeverity.WARNING,
  );

  AvoidRouterBypass() : super(name: 'avoid_router_bypass', description: "Don't navigate outside the project router.");

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (isRuleDisabled(context, name)) {
      return;
    }
    final settings = projectRouterBypassSettings(context);
    final root = context.package?.root;
    if (root == null) {
      return;
    }
    final unit = context.currentUnit ?? context.definingUnit;
    final source = relativePath(root.path, unit.file.path);
    if (source != null && matchesAnyPattern(settings.allow, source)) {
      return;
    }
    registry.addMethodInvocation(this, _Visitor(this, settings));
  }
}

const _defaultHint = 'Navigate through the project router.';

/// The navigation methods of `NavigatorState`, `Navigator`, `GoRouter` and the go_router `BuildContext` extension.
/// A state query (`of`, `maybeOf`, `canPop`, `state`) is not in the list.
const _navigatorMethods = {
  'push',
  'pushNamed',
  'pushReplacement',
  'pushReplacementNamed',
  'pushAndRemoveUntil',
  'pushNamedAndRemoveUntil',
  'popAndPushNamed',
  'pop',
  'maybePop',
  'popUntil',
  'replace',
  'replaceRouteBelow',
  'removeRoute',
  'removeRouteBelow',
  'restorablePush',
  'restorablePushNamed',
  'restorablePushReplacement',
  'restorablePushReplacementNamed',
  'restorablePushAndRemoveUntil',
  'restorablePushNamedAndRemoveUntil',
  'restorablePopAndPushNamed',
  'restorableReplace',
  'restorableReplaceRouteBelow',
};

const _goRouterMethods = {
  'go',
  'goNamed',
  'push',
  'pushNamed',
  'pushReplacement',
  'pushReplacementNamed',
  'replace',
  'replaceNamed',
  'pop',
  'popUntil',
};

/// The packages whose modal-window functions are listed in [_modalBuilders]: Flutter, and the Material and Cupertino
/// libraries published apart from it.
const _modalPackages = {'flutter', 'material_ui', 'cupertino_ui'};

/// Modal-window functions and the argument that builds the window content.
const _modalBuilders = {
  'showDialog': 'builder',
  'showAdaptiveDialog': 'builder',
  'showCupertinoDialog': 'builder',
  'showCupertinoModalPopup': 'builder',
  'showModalBottomSheet': 'builder',
  'showGeneralDialog': 'pageBuilder',
};

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.settings);

  final AnalysisRule rule;
  final RouterBypassSettings settings;

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final method = node.methodName.element;
    if (method is! MethodElement) {
      return;
    }
    final owner = _navigationOwner(method);
    if (owner == null) {
      return;
    }
    if (settings.allowInDialogBuilder && _isInModalBuilder(node)) {
      return;
    }
    if (_isInRouterClass(node)) {
      return;
    }
    rule.reportAtNode(node.methodName, arguments: ['$owner.${method.name}', settings.hint ?? _defaultHint]);
  }
}

/// `Navigator`, `GoRouter` or `BuildContext` when [method] is a navigation method of that API, otherwise `null`.
String? _navigationOwner(MethodElement method) {
  final name = method.name;
  final owner = method.enclosingElement;
  if (name == null) {
    return null;
  }
  if (owner is ClassElement) {
    if (_isFromPackage(owner, 'flutter') && (owner.name == 'NavigatorState' || owner.name == 'Navigator')) {
      return _navigatorMethods.contains(name) ? 'Navigator' : null;
    }
    if (_isFromPackage(owner, 'go_router') && owner.name == 'GoRouter') {
      return _goRouterMethods.contains(name) ? 'GoRouter' : null;
    }
  }
  if (owner is ExtensionElement && _isFromPackage(owner, 'go_router')) {
    final extended = owner.extendedType;
    if (extended is InterfaceType && extended.element.name == 'BuildContext' && _isFromPackage(extended.element, 'flutter')) {
      return _goRouterMethods.contains(name) ? 'BuildContext' : null;
    }
  }
  return null;
}

/// Whether [call] sits, at any closure depth, in the content builder of a modal-window function of [_modalPackages].
bool _isInModalBuilder(AstNode call) {
  for (AstNode? node = call.parent; node != null; node = node.parent) {
    if (node is! FunctionExpression) {
      continue;
    }
    final argument = node.parent;
    if (argument is! NamedArgument || argument.argumentExpression != node) {
      continue;
    }
    final invocation = argument.parent?.parent;
    if (invocation is! MethodInvocation) {
      continue;
    }
    final function = invocation.methodName.element;
    if (function is TopLevelFunctionElement &&
        _modalPackages.any((package) => _isFromPackage(function, package)) &&
        _modalBuilders[function.name] == argument.name.lexeme) {
      return true;
    }
  }
  return false;
}

/// Whether [call] sits, at any depth, in the body of a class annotated with `@codestyleRouter`. Only the lexically
/// enclosing class counts: the annotation is not inherited, and the annotation of a file is not looked at.
bool _isInRouterClass(AstNode call) {
  final declaration = call.thisOrAncestorOfType<ClassDeclaration>();
  return declaration != null && declaration.metadata.any(_isRouterAnnotation);
}

/// `@codestyleRouter` or `@prefix.codestyleRouter` without arguments. The name is read, not the library it comes from:
/// a project without `flutter_commons` declares the constant itself.
bool _isRouterAnnotation(Annotation annotation) {
  if (annotation.arguments != null) {
    return false;
  }
  final name = annotation.name;
  final identifier = name is PrefixedIdentifier ? name.identifier : name;
  return identifier.name == 'codestyleRouter';
}

bool _isFromPackage(Element element, String package) {
  final uri = element.library?.uri;
  return uri != null && uri.scheme == 'package' && uri.pathSegments.first == package;
}
