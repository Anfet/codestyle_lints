import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:analyzer/error/error.dart';

import '../settings.dart';

/// An interactor must not expose a DTO in its public API: it takes and returns domain models.
///
/// The rule looks at a public class or mixin whose name ends with `Interactor`. For each public
/// member (method, operator, getter, setter, field, constructor parameter) it reports every explicit
/// type annotation that mentions a type whose name ends with `Dto`, including inside `Future`, lists,
/// nullable types, function types and records. The diagnostic sits on the annotation and names the
/// first DTO found and the interactor. Private members and private classes, inferred types, local
/// variables, bodies and extensions are not reported.
class AvoidDtoInInteractorApi extends AnalysisRule {
  static const LintCode code = LintCode(
    'avoid_dto_in_interactor_api',
    "Don't expose the DTO '{0}' in the public API of the interactor '{1}'.",
    correctionMessage: 'Try accepting and returning a domain model, and map it to the DTO inside the interactor.',
    severity: DiagnosticSeverity.WARNING,
  );

  AvoidDtoInInteractorApi() : super(name: 'avoid_dto_in_interactor_api', description: "Don't expose the DTO in the public API of the interactor.");

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(RuleVisitorRegistry registry, RuleContext context) {
    if (isRuleDisabled(context, name)) {
      return;
    }
    final visitor = _Visitor(this);
    registry.addClassDeclaration(this, visitor);
    registry.addMixinDeclaration(this, visitor);
  }
}

const _interactorSuffix = 'Interactor';
const _dtoSuffix = 'Dto';

class _Visitor extends SimpleAstVisitor<void> {
  _Visitor(this.rule);

  final AnalysisRule rule;

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    _checkInterface(node.namePart.typeName.lexeme, node.body.members);
  }

  @override
  void visitMixinDeclaration(MixinDeclaration node) {
    _checkInterface(node.name.lexeme, node.body.members);
  }

  void _checkInterface(String interactor, Iterable<ClassMember> members) {
    if (!_isPublic(interactor) || !interactor.endsWith(_interactorSuffix)) {
      return;
    }
    for (final member in members) {
      if (member is MethodDeclaration) {
        if (_isPublic(member.name.lexeme)) {
          _checkType(member.returnType, interactor);
          _checkParameters(member.parameters?.parameters, interactor);
        }
      } else if (member is ConstructorDeclaration) {
        final constructor = member.name?.lexeme;
        if (constructor == null || _isPublic(constructor)) {
          _checkParameters(member.parameters.parameters, interactor);
        }
      } else if (member is FieldDeclaration) {
        if (member.fields.variables.any((variable) => _isPublic(variable.name.lexeme))) {
          _checkType(member.fields.type, interactor);
        }
      }
    }
  }

  void _checkParameters(Iterable<FormalParameter>? parameters, String interactor) {
    for (final parameter in parameters ?? const <FormalParameter>[]) {
      _checkType(parameter.type, interactor);
    }
  }

  void _checkType(TypeAnnotation? annotation, String interactor) {
    if (annotation == null) {
      return;
    }
    final dto = _firstDto(annotation.type);
    if (dto != null) {
      rule.reportAtNode(annotation, arguments: [dto, interactor]);
    }
  }
}

bool _isPublic(String name) => !name.startsWith('_');

/// The first type name ending with `Dto` in [type], searched through type arguments, function
/// parameter and return types, and record fields.
String? _firstDto(DartType? type) {
  if (type is InterfaceType) {
    final name = type.element.name;
    if (name != null && name.endsWith(_dtoSuffix)) {
      return name;
    }
    return _firstDtoIn(type.typeArguments);
  }
  if (type is FunctionType) {
    return _firstDtoIn([type.returnType, for (final parameter in type.formalParameters) parameter.type]);
  }
  if (type is RecordType) {
    return _firstDtoIn([
      for (final field in type.positionalFields) field.type,
      for (final field in type.namedFields) field.type,
    ]);
  }
  return null;
}

String? _firstDtoIn(Iterable<DartType?> types) {
  for (final type in types) {
    final dto = _firstDto(type);
    if (dto != null) {
      return dto;
    }
  }
  return null;
}
