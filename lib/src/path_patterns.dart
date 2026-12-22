import 'package:analyzer/file_system/file_system.dart';
import 'package:yaml/yaml.dart';

/// The path of [file] from [root] with `/` separators; `null` when [file] is not inside [root].
String? relativePath(String root, String file) {
  final normalizedRoot = root.replaceAll('\\', '/');
  final normalizedFile = file.replaceAll('\\', '/');
  final prefix = normalizedRoot.endsWith('/') ? normalizedRoot : '$normalizedRoot/';
  return normalizedFile.startsWith(prefix) ? normalizedFile.substring(prefix.length) : null;
}

/// The path that the relative [segments] name from the folder of [source] (a path from the package root); `null` when
/// `..` leaves the package.
String? resolveRelativeImport(String source, List<String> segments) {
  final resolved = source.split('/')..removeLast();
  for (final segment in segments) {
    if (segment == '..') {
      if (resolved.isEmpty) {
        return null;
      }
      resolved.removeLast();
    } else if (segment != '.' && segment.isNotEmpty) {
      resolved.add(segment);
    }
  }
  return resolved.join('/');
}

/// The `package:` URI that the relative import [uri] of [source] (a path from the package root) names, when the file is
/// under `lib/` and the package has a [packageName]; `null` otherwise.
String? packageImportOf(String source, String uri, String? packageName) {
  final parsed = Uri.tryParse(uri);
  if (packageName == null || parsed == null || parsed.hasScheme) {
    return null;
  }
  // The raw segments: `Uri` would drop `ui/..` from `ui/../domain/cart.dart` before `..` is resolved.
  final target = resolveRelativeImport(source, uri.split('/'));
  if (target == null || !target.startsWith('lib/')) {
    return null;
  }
  return 'package:$packageName/${target.substring('lib/'.length)}';
}

/// The `name` of the `pubspec.yaml` in [root], or `null` when it is missing, unreadable or has no name.
String? readPackageName(Folder root) {
  try {
    final file = root.getFile('pubspec.yaml');
    final pubspec = file.exists ? loadYaml(file.readAsStringSync()) : null;
    final name = pubspec is YamlMap ? pubspec['name'] : null;
    return name is String ? name : null;
  } catch (_) {
    return null;
  }
}

/// The nearest folder from [folder] upwards that holds a `pubspec.yaml`; `null` when there is none.
Folder? packageRootOf(Folder folder) {
  var current = folder;
  while (true) {
    if (current.getFile('pubspec.yaml').exists) {
      return current;
    }
    final parent = current.parent;
    if (parent.path == current.path) {
      return null;
    }
    current = parent;
  }
}

/// Whether [path] matches any of the glob [patterns] (see [_glob]).
bool matchesAnyPattern(List<String> patterns, String path) => patterns.any((pattern) => _glob(pattern).hasMatch(path));

final _globs = <String, RegExp>{};

/// The pattern as a regular expression over the whole string: `**` is any number of segments (also none), `*` any
/// characters inside one segment, `?` one character inside a segment.
RegExp _glob(String pattern) => _globs.putIfAbsent(pattern, () {
  final buffer = StringBuffer('^');
  var i = 0;
  while (i < pattern.length) {
    final char = pattern[i];
    if (pattern.startsWith('**', i)) {
      final followedBySlash = pattern.startsWith('/', i + 2);
      if (followedBySlash) {
        buffer.write('(?:.*/)?');
        i += 3;
      } else {
        // `a/**` also matches `a`: the slash before it joins the optional tail.
        final text = buffer.toString();
        if (text.endsWith('/')) {
          buffer
            ..clear()
            ..write(text.substring(0, text.length - 1))
            ..write('(?:/.*)?');
        } else {
          buffer.write('.*');
        }
        i += 2;
      }
    } else if (char == '*') {
      buffer.write('[^/]*');
      i++;
    } else if (char == '?') {
      buffer.write('[^/]');
      i++;
    } else {
      buffer.write(RegExp.escape(char));
      i++;
    }
  }
  return RegExp('$buffer\$');
});
