import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';

/// Whether [node] sits in generated code: a `.g.dart`, `.freezed.dart` or `.gen.dart` file, or a file whose leading comments contain
/// `GENERATED CODE`.
///
/// Generated code is not edited by hand, so the advice rules never report it.
bool isGeneratedCode(RuleContext context, AstNode node) {
  // The unit being visited, not the defining one: a generated part belongs to a hand-written library.
  final path = context.currentUnit?.file.path ?? '';
  if (path.endsWith('.g.dart') || path.endsWith('.freezed.dart') || path.endsWith('.gen.dart')) {
    return true;
  }
  final unit = node.thisOrAncestorOfType<CompilationUnit>();
  for (Token? comment = unit?.beginToken.precedingComments; comment != null; comment = comment.next) {
    if (comment.lexeme.contains('GENERATED CODE')) {
      return true;
    }
  }
  return false;
}
