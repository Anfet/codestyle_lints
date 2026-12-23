import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/element/type.dart';

/// The alias of Flutter that names the function type [node]: `VoidCallback` for `void Function()`, `AsyncCallback` for
/// `Future<void> Function()`; `null` for any other type.
String? callbackAlias(GenericFunctionType node) {
  if (node.typeParameters != null || node.parameters.parameters.isNotEmpty) {
    return null;
  }
  final returnType = node.returnType?.type;
  if (returnType is VoidType) {
    return 'VoidCallback';
  }
  if (returnType is InterfaceType && returnType.isDartAsyncFuture && returnType.typeArguments.single is VoidType) {
    return 'AsyncCallback';
  }
  return null;
}
