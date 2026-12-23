import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/element/type.dart';

import 'declarations.dart';

/// The `Row` or `Column` of Flutter that [node] creates; `null` for any other class.
String? flexName(InstanceCreationExpression node) {
  final type = node.staticType;
  if (type is! InterfaceType || !(isType(type, 'flutter', 'Row') || isType(type, 'flutter', 'Column'))) {
    return null;
  }
  return type.element.name;
}

/// The named argument [name] of [node].
NamedArgument? flexArgument(InstanceCreationExpression node, String name) =>
    node.argumentList.arguments.whereType<NamedArgument>().where((argument) => argument.name.lexeme == name).firstOrNull;

/// The list literal passed as `children`.
ListLiteral? flexChildren(InstanceCreationExpression node) {
  final expression = flexArgument(node, 'children')?.argumentExpression;
  return expression is ListLiteral ? expression : null;
}

/// The size of [element] when it is nothing but a gap along the main axis of [flex]: `SizedBox(height: x)` in a `Column` or
/// `SizedBox(width: x)` in a `Row`, and `VSpacer(x)` or `HSpacer(x)` of `flutter_commons`.
Expression? gapSize(CollectionElement element, String flex) {
  if (element is! InstanceCreationExpression) {
    return null;
  }
  final type = element.staticType;
  final arguments = element.argumentList.arguments;
  if (type is! InterfaceType || arguments.length != 1) {
    return null;
  }
  final column = flex == 'Column';
  final argument = arguments.first;
  if (isType(type, 'flutter', 'SizedBox')) {
    return argument is NamedArgument && argument.name.lexeme == (column ? 'height' : 'width') ? argument.argumentExpression : null;
  }
  if (isType(type, 'flutter_commons', column ? 'VSpacer' : 'HSpacer')) {
    return argument is Expression ? argument : null;
  }
  return null;
}

/// The size of the gaps of [node] when its children are widgets with one and the same gap between all neighbours, so that
/// `spacing` can replace the gaps; `null` otherwise.
Expression? uniformGap(InstanceCreationExpression node) {
  final flex = flexName(node);
  final elements = flex == null ? null : flexChildren(node)?.elements;
  if (flex == null || elements == null || elements.length < 3 || elements.length.isEven || flexArgument(node, 'spacing') != null) {
    return null;
  }
  // `spaceBetween` and its siblings count the gap widgets as children, so removing them would move the others.
  final alignment = flexArgument(node, 'mainAxisAlignment')?.argumentExpression.toSource() ?? '';
  if (alignment.contains('space')) {
    return null;
  }
  Expression? size;
  for (var i = 0; i < elements.length; i++) {
    final element = elements[i];
    final gap = gapSize(element, flex);
    if (i.isEven) {
      if (element is! Expression || gap != null) {
        return null;
      }
    } else {
      if (gap == null || gap is NullLiteral || (size != null && size.toSource() != gap.toSource())) {
        return null;
      }
      size = gap;
    }
  }
  return size;
}
