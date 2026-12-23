import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';

import '../generated_code.dart';
import '../path_patterns.dart';
import '../settings.dart';

/// An API that the project forbids in some of its files is not used there.
///
/// The project lists the names under `codestyle_lints: restricted_api:` (see [RestrictedApi]); without the list the rule
/// reports nothing. A name is compared with what the reference resolves to: a bare name is a class or a top-level
/// declaration, `Owner.member` a member or a named constructor, and `member<Type>` a generic call with that type argument.
/// The file that declares the API, import combinators, documentation comments and generated code are not reported.
class RestrictedApiRule extends AnalysisRule {
  static const LintCode code = LintCode(
    'restricted_api',
    "Don't use '{0}' here.",
    correctionMessage: '{1}',
    severity: DiagnosticSeverity.INFO,
  );

  RestrictedApiRule() : super(name: 'restricted_api', description: 'Keep the APIs the project forbids out of its files.');

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (isRuleDisabled(context, name)) {
      return;
    }
    final entries = projectRestrictedApis(context);
    final root = context.package?.root;
    if (entries.isEmpty || root == null) {
      return;
    }
    final unit = context.currentUnit ?? context.definingUnit;
    final source = relativePath(root.path, unit.file.path);
    if (source == null) {
      return;
    }
    final applicable = [
      for (final entry in entries)
        if (matchesAnyPattern(entry.from, source) && !matchesAnyPattern(entry.except, source)) entry,
    ];
    if (applicable.isEmpty) {
      return;
    }
    final visitor = _Visitor(this, context, applicable);
    registry.addNamedType(this, visitor);
    registry.addSimpleIdentifier(this, visitor);
    registry.addConstructorName(this, visitor);
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule, this.context, this.entries);

  final AnalysisRule rule;
  final RuleContext context;

  /// The entries whose `from` matches the analyzed file, in the order of the list.
  final List<RestrictedApi> entries;

  @override
  void visitNamedType(NamedType node) => _check(node, node.name.offset, node.name.length, node.element);

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (node.thisOrAncestorOfType<Comment>() != null || node.thisOrAncestorOfType<Combinator>() != null) {
      return;
    }
    final parent = node.parent;
    final typeArguments = parent is MethodInvocation && parent.methodName == node ? parent.typeArguments : null;
    _check(node, node.offset, node.length, node.element, typeArguments: typeArguments);
  }

  @override
  void visitConstructorName(ConstructorName node) {
    final name = node.name;
    if (name != null) {
      _check(node, name.offset, name.length, node.element);
    }
  }

  void _check(AstNode node, int offset, int length, Element? element, {TypeArgumentList? typeArguments}) {
    final name = element?.name;
    if (element == null || name == null || element.library == context.libraryElement) {
      return;
    }
    // A local variable or a parameter has no owner and is no API of the project.
    final owner = switch (element.enclosingElement) {
      LibraryElement() => '',
      InterfaceElement(name: final owner?) => owner,
      ExtensionElement(name: final owner?) => owner,
      _ => null,
    };
    if (owner == null) {
      return;
    }
    final uri = element.library?.uri;
    final arguments = typeArguments?.arguments.map((argument) => argument.toSource()).join(', ');
    for (final entry in entries) {
      for (final pattern in entry.names) {
        if (!_matches(pattern, owner: owner, name: name, typeArguments: arguments) || !_fromLibrary(entry.libraries, uri)) {
          continue;
        }
        if (!isGeneratedCode(context, node)) {
          final hint = entry.hint ?? 'Try what the project uses here instead.';
          rule.reportAtOffset(offset, length, arguments: [pattern, hint]);
        }
        return;
      }
    }
  }
}

/// `Owner.member<Type>`, with the owner and the type arguments optional.
final _pattern = RegExp(r'^(?:(\w+)\.)?(\w+)(?:<(.+)>)?$');

bool _matches(String pattern, {required String owner, required String name, required String? typeArguments}) {
  final match = _pattern.firstMatch(pattern);
  if (match == null || match[2] != name) {
    return false;
  }
  if (match[3] != null && match[3] != typeArguments) {
    return false;
  }
  // A bare name is a top-level declaration; with type arguments it is a generic call of any owner.
  return match[1] == null ? (owner.isEmpty || match[3] != null) : match[1] == owner;
}

/// Whether [uri] is one of [libraries]: a package name, or a whole URI such as `dart:ui`. No list accepts any library.
bool _fromLibrary(List<String> libraries, Uri? uri) =>
    libraries.isEmpty ||
    uri != null &&
        libraries.any((library) => library.contains(':') ? '$uri' == library : uri.scheme == 'package' && uri.pathSegments.first == library);
