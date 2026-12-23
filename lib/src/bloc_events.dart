import 'package:analyzer/dart/element/element.dart';

import 'declarations.dart';

/// Whether [element] is a concrete Bloc event: a class that can be created and has `BlocEvent` of `flutter_commons` among
/// its supertypes.
bool isConcreteBlocEvent(InterfaceElement element) =>
    element is ClassElement &&
    !element.isAbstract &&
    !element.isSealed &&
    element.allSupertypes.any((type) => isType(type, 'flutter_commons', 'BlocEvent'));

/// Whether the event [element] is a subclass of another event class, not `BlocEvent` itself.
bool hasParentEvent(InterfaceElement element) => element.allSupertypes.any(
  (type) => type.element is ClassElement && type.element.allSupertypes.any((parent) => isType(parent, 'flutter_commons', 'BlocEvent')),
);
