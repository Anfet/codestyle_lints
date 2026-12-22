import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/element/element.dart';

/// The packages whose widgets and keys the UI handle advice knows: Flutter and the Material library split from it.
const _materialPackages = {'flutter', 'material_ui'};

/// Flutter controls that are interactive whatever their arguments.
const _controls = {
  'ElevatedButton',
  'FilledButton',
  'OutlinedButton',
  'TextButton',
  'IconButton',
  'FloatingActionButton',
  'TextField',
  'TextFormField',
  'Checkbox',
  'Switch',
  'Radio',
};

/// Flutter widgets that are interactive only with a tap or long-press callback.
const _tapTargets = {'ListTile', 'InkWell', 'GestureDetector'};

/// The tap and long-press callbacks that make a widget of [_tapTargets] interactive.
const _tapCallbacks = {'onTap', 'onLongPress'};

/// Whether [element] is declared by Flutter or by `material_ui`.
bool _isMaterial(Element element) {
  final uri = element.library?.uri;
  return uri != null && uri.scheme == 'package' && _materialPackages.contains(uri.pathSegments.first);
}

/// The class whose constructor [node] calls; `null` when the creation is not resolved.
InterfaceElement? _createdClass(InstanceCreationExpression node) {
  final constructor = node.constructorName.element;
  return constructor is ConstructorElement ? constructor.enclosingElement : null;
}

/// The named argument [name] of [arguments], or `null` when it is not passed.
NamedArgument? namedArgument(ArgumentList arguments, String name) {
  for (final argument in arguments.arguments) {
    if (argument is NamedArgument && argument.name.lexeme == name) {
      return argument;
    }
  }
  return null;
}

/// Whether [node] creates an interactive control: a Flutter control of the fixed list, a `ListTile`, `InkWell` or
/// `GestureDetector` with `onTap` or `onLongPress`, or a class of the project listed in [projectWidgets].
bool isInteractiveWidget(InstanceCreationExpression node, Set<String> projectWidgets) {
  final type = _createdClass(node);
  if (type == null) {
    return false;
  }
  final name = type.name;
  if (projectWidgets.contains(name)) {
    return true;
  }
  if (!_isMaterial(type)) {
    return false;
  }
  if (_controls.contains(name)) {
    return true;
  }
  return _tapTargets.contains(name) && _tapCallbacks.any((callback) => namedArgument(node.argumentList, callback) != null);
}

/// Whether [node] sits in the declaration of a class listed in [projectWidgets], or of the Flutter `State` of such a class:
/// that class is the UI kit control, and its place of use carries the key.
bool isInsideProjectWidget(AstNode node, Set<String> projectWidgets) {
  final declaration = node.thisOrAncestorOfType<ClassDeclaration>();
  if (declaration == null) {
    return false;
  }
  if (projectWidgets.contains(declaration.namePart.typeName.lexeme)) {
    return true;
  }
  final supertype = declaration.declaredFragment?.element.supertype;
  return supertype != null &&
      supertype.element.name == 'State' &&
      _isMaterial(supertype.element) &&
      projectWidgets.contains(supertype.typeArguments.firstOrNull?.element?.name);
}

/// Whether [node] is the `child` of a Flutter `Tooltip`, or of a `Semantics` with a `label`: the parent labels the control.
bool isLabeledByParent(InstanceCreationExpression node) {
  final argument = node.parent;
  final parent = argument?.parent?.parent;
  if (argument is! NamedArgument || argument.name.lexeme != 'child' || parent is! InstanceCreationExpression) {
    return false;
  }
  final type = _createdClass(parent);
  if (type == null || !_isMaterial(type)) {
    return false;
  }
  return type.name == 'Tooltip' || (type.name == 'Semantics' && namedArgument(parent.argumentList, 'label') != null);
}

/// Whether [node] creates a `Key` or a `ValueKey` of Flutter, the keys a UI check finds a widget by.
bool isWidgetKey(InstanceCreationExpression node) {
  final type = _createdClass(node);
  return type != null && (type.name == 'Key' || type.name == 'ValueKey') && _isMaterial(type);
}

/// Whether [node] creates a `Key`, `ValueKey` or `ObjectKey` of Flutter.
bool isWidgetKeyOrObjectKey(InstanceCreationExpression node) {
  final type = _createdClass(node);
  return type != null && (type.name == 'ObjectKey' || isWidgetKey(node));
}

/// The value of the key [node] creates: its first positional argument, or `null` without one.
Expression? keyValue(InstanceCreationExpression node) {
  for (final argument in node.argumentList.arguments) {
    if (argument is Expression) {
      return argument;
    }
  }
  return null;
}

/// The builder parameters that take an item builder, by the class that declares them: the `index` is the second parameter
/// of each of these functions.
const _itemBuilders = {
  'ListView': {'itemBuilder', 'separatorBuilder'},
  'GridView': {'itemBuilder'},
  'PageView': {'itemBuilder'},
  'SliverChildBuilderDelegate': {'builder'},
};

/// The `index` parameters of the item builders that enclose [node]: the second parameter of a function passed as
/// `itemBuilder` or `separatorBuilder` of `ListView`, `GridView` or `PageView`, or as the builder of
/// `SliverChildBuilderDelegate`.
Set<Element> enclosingItemIndexes(AstNode node) {
  final indexes = <Element>{};
  for (AstNode? current = node.parent; current != null; current = current.parent) {
    if (current is! FunctionExpression) {
      continue;
    }
    final parameters = current.parameters?.parameters;
    if (parameters == null || parameters.length < 2 || !_isItemBuilder(current)) {
      continue;
    }
    if (parameters[1].declaredFragment?.element case final index?) {
      indexes.add(index);
    }
  }
  return indexes;
}

/// Whether [function] is passed as an item builder of [_itemBuilders].
bool _isItemBuilder(FunctionExpression function) {
  final parent = function.parent;
  final argument = parent is NamedArgument ? parent : function;
  final parameter = argument.correspondingParameter;
  final creation = argument.parent?.parent;
  if (parameter == null || creation is! InstanceCreationExpression) {
    return false;
  }
  final type = _createdClass(creation);
  return type != null && _isMaterial(type) && (_itemBuilders[type.name]?.contains(parameter.name) ?? false);
}
