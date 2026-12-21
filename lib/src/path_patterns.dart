/// The path of [file] from [root] with `/` separators; `null` when [file] is not inside [root].
String? relativePath(String root, String file) {
  final normalizedRoot = root.replaceAll('\\', '/');
  final normalizedFile = file.replaceAll('\\', '/');
  final prefix = normalizedRoot.endsWith('/') ? normalizedRoot : '$normalizedRoot/';
  return normalizedFile.startsWith(prefix) ? normalizedFile.substring(prefix.length) : null;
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
