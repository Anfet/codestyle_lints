import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/type.dart';

/// Whether [element] is declared by a library of [package].
bool isFromPackage(Element element, String package) {
  final uri = element.library?.uri;
  return uri != null && uri.scheme == 'package' && uri.pathSegments.first == package;
}

/// Whether [type] is the type [name] that [package] declares.
bool isType(InterfaceType type, String package, String name) => type.element.name == name && isFromPackage(type.element, package);

/// Whether [element] is the type [name] of [package] or has it among its supertypes.
bool isSubtypeOf(InterfaceElement element, String package, String name) =>
    (element.name == name && isFromPackage(element, package)) || element.allSupertypes.any((type) => isType(type, package, name));
